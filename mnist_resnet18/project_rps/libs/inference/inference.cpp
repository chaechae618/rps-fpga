#include <assert.h>
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <cassert>
#include <cstdio>
#include <termios.h>
#include <pthread.h>

#include <math.h>
#include <signal.h>
#include <unistd.h>
#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <memory>
#include <mutex>
#include <queue>
#include <string>
#include <thread>
#include <vector>
#include <opencv2/core/core.hpp>
#include <opencv2/highgui/highgui.hpp>
#include <opencv2/imgproc/imgproc.hpp>
#include <opencv2/opencv.hpp>
#include <sys/time.h>
#include <ctime>

// Header files for Vitis AI advanced APIs
#include <dnndk/dnndk.h>

#include "inference.h"
#include "module.h"

/* DPU Kernel name for Resnet18 (vai_c_caffe --net_name rps_resnet18) */
#define KERNEL_RESNET18 "rps_resnet18_0"
/* Input Node for Kernel Resnet18 */
#define INPUT_NODE      "conv1"
/* Output Node for Kernel Resnet18 */
#define OUTPUT_NODE     "fc1000"

#define INFER_BOX_X 300
#define INFER_BOX_Y 128

#define INFER_BOX_WIDTH 224
#define INFER_BOX_HEIGHT 224

#define BASE_WORDS_PATH "/media/sd-mmcblk0p1/words.txt"

/*
 * Rock-Paper-Scissors game (replaces the MNIST Top-1 display).
 * Class order = words.txt = rps/common.py CLASSES.
 */
enum { RPS_ROCK = 0, RPS_PAPER, RPS_SCISSORS, RPS_NONE, RPS_NUM };
static const char *MOVE_TEXT[RPS_NUM] = { "ROCK", "PAPER", "SCISSORS", "-" };

#define RPS_CONF_TH       0.70f   /* below this the frame counts as "not sure" */
#define RPS_STABLE_FRAMES 4       /* same gesture this many frames in a row = played */

/* Overlay is 32-bit with alpha; 0xFF0000FF is the colour the MNIST app used for its text. */
#define COLOR_TEXT  0xFF0000FF
#define COLOR_WIN   0xFF00FF00
#define COLOR_DRAW  0xFFFFFFFF
#define COLOR_LOSE  0xFF0000FF

typedef struct {
	int last;          /* last confident class (-1 = not sure) */
	int stable;        /* consecutive frames of `last` */
	int waitRelease;   /* round shown, waiting for the hand to leave the box */
	int win, lose, draw;
	int shownLive;     /* live guess currently on screen */
} RPSGAME;
static RPSGAME game = { -1, 0, 0, 0, 0, 0, -2 };

typedef struct {
	cv::Mat frame;
	unsigned char* buf;
} FrameInfo;

using namespace std;
using namespace std::chrono;
using namespace cv;

DPUKernel *kernelResnet18;
DPUTask *taskResnet18;

pthread_mutex_t printMutex = PTHREAD_MUTEX_INITIALIZER;
std::queue<LBTN_RECT> objRectQueue; 
std::queue<FrameInfo> fgQueue;
pthread_mutex_t fgQueueMutex = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t fgQueueCondFull = PTHREAD_COND_INITIALIZER;
pthread_cond_t fgQueueCondEmpty = PTHREAD_COND_INITIALIZER;

int dpuSetInputImageWithScale(DPUTask *task, const char* nodeName, const cv::Mat &image, float *mean, float scale, int idx)
{
    int value;
    int8_t *inputAddr;
    unsigned char *resized_data;
    cv::Mat newImage;
    float scaleFix;
    int height, width, channel;

    height = dpuGetInputTensorHeight(task, nodeName, idx);
    width = dpuGetInputTensorWidth(task, nodeName, idx);
    channel = dpuGetInputTensorChannel(task, nodeName, idx);

    if (height == image.rows && width == image.cols) {
        newImage = image;
    } else {
        newImage = cv::Mat (height, width, CV_8SC3,
                    (void*)dpuGetInputTensorAddress(task, nodeName, idx));
        cv::resize(image, newImage, newImage.size(), 0, 0, cv::INTER_LINEAR);
    }
    resized_data = newImage.data;

    inputAddr = dpuGetInputTensorAddress(task, nodeName, idx);
    scaleFix = dpuGetInputTensorScale(task, nodeName, idx);

    scaleFix = scaleFix*scale;

    if (newImage.channels() == 1) {
        for (int idx_h=0; idx_h<height; idx_h++) {
            for (int idx_w=0; idx_w<width; idx_w++) {
                for (int idx_c=0; idx_c<channel; idx_c++) {
                    value = *(resized_data+idx_h*width*channel+idx_w*channel+idx_c);
                    value = (int)((value - *(mean+idx_c)) * scaleFix);
                    inputAddr[idx_h*newImage.cols+idx_w] = (char)value;
                }
            }
        }
    } else {
#ifdef USE_NEON_OPT
        dpuProcessNormalizion(inputAddr, newImage.data, newImage.rows, newImage.cols, mean, scaleFix, newImage.step1());
#else
        for (int idx_h=0; idx_h<newImage.rows; idx_h++) {
            for (int idx_w=0; idx_w<newImage.cols; idx_w++) {
                for (int idx_c=0; idx_c<3; idx_c++) {
                    value = (int)((newImage.at<Vec3b>(idx_h, idx_w)[idx_c] - mean[idx_c]) * scaleFix);
                    inputAddr[idx_h*newImage.cols*3+idx_w*3+idx_c] = (char)value;
                }
            }
        }
#endif
    }

    return 0;
}

int dpuSetInputImage2(DPUTask *task, const char* nodeName, const cv::Mat &image, int idx)
{
    float mean[3];

    dpuGetKernelMean(task,mean,image.channels()); //This API is only available for Caffe model
    return dpuSetInputImageWithScale(task, nodeName, image, mean, 1.0f, idx);
}

void draw_pixel( unsigned short color, int32_t x, int32_t y)
{
	unsigned short *pSurfaceData = NULL;

	pSurfaceData = (unsigned short*)pZynqDevice->pZynqMmap->pOVERLAY0+((((y)*FB_X_RES)+(x)));
	*pSurfaceData = color;
}

void draw_bitmap( FT_Bitmap* bitmap, FT_Int x, FT_Int y, unsigned int color)
{
	FT_Int  i, j, p, q;
	FT_Int  x_max = x + bitmap->width;
	FT_Int  y_max = y + bitmap->rows;
	unsigned int *pSurfaceData = NULL;

    // for simplicity, we assume that `bitmap->pixel_mode' 
	// is `FT_PIXEL_MODE_GRAY' (i.e., not a bitmap font)   
    for ( i = x, p = 0; i < x_max; i++, p++ ) {
       	for ( j = y, q = 0; j < y_max; j++, q++ ) {
       		if ( i < 0 || j < 0 || i >= FB_X_RES|| j >= FB_Y_RES){
    			continue;
           	}

			pSurfaceData = (unsigned int*)pZynqDevice->pZynqMmap->pOVERLAY0+((((j)*FB_X_RES)+(i)));
			if(bitmap->buffer[q * bitmap->width + p] > 200) *pSurfaceData = color;
        }
    }
}

void draw_font(PDETECTFONT detectFont, char* text, int len, int pos_x, int pos_y, unsigned int color)
{
	int n;
    FT_Vector     pen;
    FT_Error      error;

    // the pen position in 26.6 cartesian space coordinates; 
    // start at (300,200) relative to the upper left corner  
    pen.x = pos_x;// * 64;
    pen.y = pos_y;// * 64;

	for ( n = 0; n < len; n++ )
    	{
        	// set transformation
        	//FT_Set_Transform( detectFont->face, &matrix, &pen );
        	// load glyph image into the slot (erase previous one)
        	error = FT_Load_Char( detectFont->face, text[n], FT_LOAD_RENDER );
        	if ( error ){
            		continue;                 // ignore errors
        	}
        	// now, draw to our target surface (convert position)

			draw_bitmap( &detectFont->slot->bitmap, pos_x + n*50, pos_y, color);

        	// increment pen position
        	pen.x += detectFont->slot->advance.x;
        	pen.y += detectFont->slot->advance.y;
   	}
}

/* Text with real glyph advances and a chosen size; (x, y) is the baseline start. */
void draw_text(const char* text, int x, int y, int pt, unsigned int color)
{
	FT_Set_Char_Size(pDetectFont->face, pt * 64, 0, 100, 0);
	for (const char *c = text; *c; c++) {
		if (FT_Load_Char(pDetectFont->face, *c, FT_LOAD_RENDER))
			continue;
		FT_GlyphSlot g = pDetectFont->slot;
		draw_bitmap(&g->bitmap, x + g->bitmap_left, y - g->bitmap_top, color);
		x += g->advance.x >> 6;
	}
}

int initFont(char* fontfile)
{
    pDetectFont = (PDETECTFONT)malloc(sizeof(DETECTFONT));
   	FT_Init_FreeType( &pDetectFont->library );              //initialize library
    // error handling omitted
    FT_New_Face( pDetectFont->library, fontfile, 0, &pDetectFont->face ); //create face object
    // error handling omitted
    // use 50pt at 100dpi
    //FT_Set_Char_Size( pDetectFont->face, 50 * 64, 0, 100, 0 );     
	FT_Set_Char_Size( pDetectFont->face, 35 * 64, 0, 132, 0);    

    // set character size
    pDetectFont->slot = pDetectFont->face->glyph;

    return 1;
}

void termFont()
{
    if(pDetectFont != NULL){
       	FT_Done_Face    ( pDetectFont->face );
       	FT_Done_FreeType( pDetectFont->library );
    }
}

static void putQueue(VIDEO_DATA *pVD)
{
	if(fgQueue.size() < 3)
	{
		FrameInfo fgInfo;
		fgInfo.buf = (unsigned char*)pVD->data;
		fgQueue.push(fgInfo);
		//printf("Image Pushed.\n\r");
		pthread_cond_signal(&fgQueueCondEmpty);
	}
}
// static int n = 0;
extern "C" void videoCaptureCallback(VIDEO_DATA *pdata)
{
    // char filename[128];
    // cv::Mat srcImage(480, 800, CV_8UC3, pdata->data);
    // sprintf(filename, "%d.jpg",n++);
    // cv::imwrite(filename, srcImage);
	putQueue(pdata);
}

void dpu_init()
{
	// Attach to DPU driver and prepare for running
	dpuOpen();

	kernelResnet18 = dpuLoadKernel(KERNEL_RESNET18);
	printf("Load DPU Kernel Done.\r\n");
	taskResnet18 = dpuCreateTask(kernelResnet18, 0);
	printf("Create DPU Task Done.\r\n");
}

void dpu_close()
{
	// Destroy DPU Task & free resources
	dpuDestroyTask(taskResnet18);

	// Destroy DPU Kernel & free resources
	dpuDestroyKernel(kernelResnet18);

	// Dettach from DPU driver & free resources
	dpuClose();
}

/**
 * @brief load kinds from file to a vector
 *
 * @param path - path of the kinds file
 * @param kinds - the vector of kinds string
 *
 * @return none
 */
void LoadWords(string const &path, vector<string> &kinds) {
    kinds.clear();
    fstream fkinds(path);
    if (fkinds.fail()) {
        fprintf(stderr, "Error : Open %s failed.\n", path.c_str());
        exit(1);
    }
    string kind;
    while (getline(fkinds, kind)) {
        kinds.push_back(kind);
    }

    fkinds.close();
}

/**
 * @brief calculate softmax
 *
 * @param data - pointer to input buffer
 * @param size - size of input buffer
 * @param result - calculation result
 *
 * @return none
 */
void CPUCalcSoftmax(const float *data, size_t size, float *result) {
    assert(data && result);
    double sum = 0.0f;

    for (size_t i = 0; i < size; i++) {
        result[i] = exp(data[i]);
        sum += result[i];
    }

    for (size_t i = 0; i < size; i++) {
        result[i] /= sum;
    }
}

/**
 * @brief Get top k results according to its probability
 *
 * @param d - pointer to input data
 * @param size - size of input data
 * @param k - calculation result
 * @param vkinds - vector of kinds
 *
 * @return none
 */
/* LCD layout (800x480, inference box at x 300..524, y 128..352) */
static void drawScore()
{
	char s[64];
	snprintf(s, sizeof(s), "W %d   L %d   D %d", game.win, game.lose, game.draw);
	lcdClear(540, 440, 260, 40);
	draw_text(s, 550, 470, 16, COLOR_DRAW);
}

static void drawLive(int cls, float prob)
{
	char s[64];
	if (cls == game.shownLive)
		return;
	game.shownLive = cls;
	lcdClear(300, 356, 230, 40);
	if (cls < 0)
		snprintf(s, sizeof(s), "...");
	else
		snprintf(s, sizeof(s), "%s %d%%", MOVE_TEXT[cls], (int)(prob * 100));
	draw_text(s, 305, 385, 14, COLOR_DRAW);
}

static void drawRound(int you, int cpu)
{
	/* rock 0 < paper 1 < scissors 2 < rock: (you - cpu + 3) % 3 -> 0 draw, 1 win, 2 lose */
	int r = (you - cpu + 3) % 3;
	const char *txt[] = { "DRAW", "YOU WIN!", "YOU LOSE" };
	unsigned int col[] = { COLOR_DRAW, COLOR_WIN, COLOR_LOSE };

	if (r == 0) game.draw++; else if (r == 1) game.win++; else game.lose++;

	lcdClear(0, 190, 299, 80);
	lcdClear(526, 190, 274, 80);
	lcdClear(200, 395, 340, 85);
	draw_text(MOVE_TEXT[you], 20, 250, 28, COLOR_TEXT);
	draw_text(MOVE_TEXT[cpu], 545, 250, 28, COLOR_TEXT);
	draw_text(txt[r], 230, 460, 36, col[r]);
	drawScore();
	printf("[RPS] you %s  cpu %s  -> %s   (W%d L%d D%d)\r\n",
	       MOVE_TEXT[you], MOVE_TEXT[cpu], txt[r], game.win, game.lose, game.draw);
}

static void drawPrompt()
{
	lcdClear(200, 395, 340, 85);
	draw_text("SHOW YOUR HAND", 235, 450, 22, COLOR_DRAW);
}

/*
 * One frame of the game: a gesture counts once it is confident for RPS_STABLE_FRAMES frames;
 * the next round starts after the box has been empty ("none") for the same number of frames.
 */
void gameUpdate(const float *prob, int size)
{
	int cls = 0;
	for (int i = 1; i < size; i++)
		if (prob[i] > prob[cls]) cls = i;
	float p = prob[cls];
	if (p < RPS_CONF_TH) cls = -1;

	if (cls == game.last) game.stable++;
	else { game.last = cls; game.stable = 1; }
	drawLive(cls, p);

	if (game.stable != RPS_STABLE_FRAMES)
		return;
	if (game.waitRelease) {
		if (cls == RPS_NONE) {
			game.waitRelease = 0;
			drawPrompt();
		}
	} else if (cls >= 0 && cls != RPS_NONE) {
		drawRound(cls, rand() % 3);
		game.waitRelease = 1;
	}
}

/**
 * @brief Run DPU Task for Lenet
 *
 * @param taskResnet18 - pointer to Lenet Task
 *
 * @return none
 */
void runResnet18(Mat &img) {
	assert(taskResnet18);

	/* Load all kinds words once (rock / paper / scissors / none) */
	static vector<string> kinds;
	if (kinds.empty())
		LoadWords(BASE_WORDS_PATH, kinds);
	if (kinds.size() != RPS_NUM) {
        	cerr << "\nError: words.txt must list " << RPS_NUM << " classes." << endl;
        	return;
	}

    /* Get channel count of the output Tensor for Lenet Task  */
	int channel = dpuGetOutputTensorChannel(taskResnet18, OUTPUT_NODE);
	//int channel = 10;
	//printf("Channel : %d\r\n", channel);
    
	float *softmax = new float[channel];
	float *FCResult = new float[channel];
	
	dpuSetInputImage2(taskResnet18, INPUT_NODE, img, 0);

	/* Launch RetNet18 Task */
    dpuRunTask(taskResnet18);

    /* Get FC result and convert from INT8 to FP32 format */
    dpuGetOutputTensorInHWCFP32(taskResnet18, OUTPUT_NODE, FCResult, channel);

	/* Calculate softmax on CPU and advance the game */
    CPUCalcSoftmax(FCResult, channel, softmax);
    gameUpdate(softmax, channel);
	
	delete[] softmax;
	delete[] FCResult;
}

void inference(cv::Mat srcImg)
{
	runResnet18(srcImg);
}

int findRoI(unsigned char *pData, int width, int height)
{
	// cv::Mat srcImage(height, width, CV_8UC2, pData);
	// cv::Mat cropSrc;
	// cv::Mat grayImage(INFER_BOX_WIDTH, INFER_BOX_HEIGHT, CV_8UC1);
	// cv::Mat rgbImage(INFER_BOX_WIDTH, INFER_BOX_HEIGHT, CV_8UC3);

	// cropSrc = srcImage(cv::Rect(INFER_BOX_X, INFER_BOX_Y, INFER_BOX_WIDTH, INFER_BOX_HEIGHT));
	
	// cv::cvtColor(cropSrc, grayImage, cv::COLOR_BGR5652GRAY, 0);
	// cv::threshold(grayImage, grayImage, 100, 255, THRESH_BINARY);
	// cv::cvtColor(grayImage, rgbImage, cv::COLOR_GRAY2RGB);


	cv::Mat srcImage(height, width, CV_8UC3, pData);
    cv::Mat rgbImage = srcImage.clone();
    cv::Mat cropSrc;
    cv::Mat grayImage(INFER_BOX_WIDTH, INFER_BOX_HEIGHT, CV_8UC1);
	cv::Mat resizeRgbImage(INFER_BOX_WIDTH, INFER_BOX_HEIGHT, CV_8UC3);

    cropSrc = rgbImage(cv::Rect(INFER_BOX_X, INFER_BOX_Y, INFER_BOX_WIDTH, INFER_BOX_HEIGHT));

	/* RPS model is trained on gray x3, raw 0..255 (rps/common.py to_net_input).
	   No binary threshold: that is what made the MNIST demo fail under room light. */
    cv::cvtColor(cropSrc, grayImage, cv::COLOR_RGB2GRAY, 0);
	cv::cvtColor(grayImage, resizeRgbImage, cv::COLOR_GRAY2RGB);


	inference(resizeRgbImage);

	return 0;
}

void* capture(void* arg)
{
	FrameInfo captureFrameInfo;

	PINFERENCE pInference = (PINFERENCE) arg;
	while(pInference->captureLoop){
		pthread_mutex_lock(&fgQueueMutex);
		while (fgQueue.empty()) {
			pthread_cond_wait(&fgQueueCondEmpty, &fgQueueMutex);
		}

		captureFrameInfo = fgQueue.front();
		fgQueue.pop();
		
		findRoI(captureFrameInfo.buf, FB_X_RES, FB_Y_RES);

		pthread_cond_signal(&fgQueueCondFull);
		pthread_mutex_unlock(&fgQueueMutex);
	}
	return NULL;
}

extern "C" int initInference(PFNINFERENCENOTIFY pfnInferenceReusltNotify)
{
	pInference = (PINFERENCE)malloc(sizeof(INFERENCE));

	pInference->captureLoop = 1;
	pInference->isCapture = 0;
	pInference->pfnInferenceNotify = pfnInferenceReusltNotify;

	dpu_init();

	LBTN_RECT objRect;
	objRect.sX = INFER_BOX_X;
	objRect.sY = INFER_BOX_Y;
	objRect.objH = INFER_BOX_WIDTH;
	objRect.objW = INFER_BOX_HEIGHT;
	lcdDraw(objRect, 0x7F00FF00, 5);

	initFont((char*)"/media/sd-mmcblk0p1/NanumSquareRoundR.ttf");

	srand((unsigned)time(NULL));
	draw_text("ROCK PAPER SCISSORS", 190, 60, 24, COLOR_TEXT);
	draw_text("YOU", 110, 170, 20, COLOR_DRAW);
	draw_text("CPU", 625, 170, 20, COLOR_DRAW);
	drawScore();
	drawPrompt();

	pthread_create(&pInference->capture_thd, NULL, capture, (void*)pInference);

	return 1;
}

extern "C" int termInference()
{
	pInference->captureLoop = 0;
	pthread_join(pInference->capture_thd, NULL);
	dpu_close();

	if(pInference != NULL){
		free(pInference);
		pInference = NULL;
	}

	termFont();

	return 1;
}

extern "C" void sendMain(char* msg)
{
}

