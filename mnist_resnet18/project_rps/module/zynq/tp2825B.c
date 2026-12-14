
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <sys/mman.h>

//#include "device.h"
#include "module.h"
#include "tracex.h"
#include "tp2825B.h"
#include "tp2802_def.h"

#define CVBS_960H        1
//#define DEFAULT_FORMAT      TP2802_1080P30
#define DEFAULT_FORMAT      TP2802_1080P25

//static int HDC_enable = 1;
static int mode = DEFAULT_FORMAT;
//static int chips = 1;
#if 0
static int output[] = { //EMB422_16BIT, //for TP2825B
	MIPI_2LANES,  //for TP2850
};
#else
static int output[] = { SEP656_8BIT, //for TP2825B
	//MIPI_2LANES,  //for TP2850
};
#endif

static unsigned int id[MAX_CHIPS];

unsigned int ConvertACPV1Data(unsigned char dat)
{
	unsigned int i, tmp=0;
	for(i = 0; i < 8; i++){
		tmp <<= 3;

		if(0x01 & dat) tmp |= 0x06;
		else tmp |= 0x04;

		dat >>= 1;
	}
	return tmp;
}
void tp28xx_byte_write(int fd, unsigned char addr, unsigned char data)
{
	I2CWriteReg( fd, TP2825B_DEVICE_ID, addr, data);
}
unsigned char tp28xx_byte_read(int fd, unsigned char addr)
{
	return I2CReadReg (fd, TP2825B_DEVICE_ID, addr);
}

static void tp2802_write_table(int fd, unsigned char addr, unsigned char *tbl_ptr, unsigned char tbl_cnt)
{
	unsigned char i = 0;
	for(i = 0; i < tbl_cnt; i ++){
		tp28xx_byte_write(fd, (addr + i), *(tbl_ptr + i));
	}
}

unsigned char ReverseByte(unsigned char dat)
{

	static const unsigned char BitReverseTable256[] = {
		0x00, 0x80, 0x40, 0xC0, 0x20, 0xA0, 0x60, 0xE0, 0x10, 0x90, 0x50, 0xD0, 0x30, 0xB0, 0x70, 0xF0,
		0x08, 0x88, 0x48, 0xC8, 0x28, 0xA8, 0x68, 0xE8, 0x18, 0x98, 0x58, 0xD8, 0x38, 0xB8, 0x78, 0xF8,
		0x04, 0x84, 0x44, 0xC4, 0x24, 0xA4, 0x64, 0xE4, 0x14, 0x94, 0x54, 0xD4, 0x34, 0xB4, 0x74, 0xF4,
		0x0C, 0x8C, 0x4C, 0xCC, 0x2C, 0xAC, 0x6C, 0xEC, 0x1C, 0x9C, 0x5C, 0xDC, 0x3C, 0xBC, 0x7C, 0xFC,
		0x02, 0x82, 0x42, 0xC2, 0x22, 0xA2, 0x62, 0xE2, 0x12, 0x92, 0x52, 0xD2, 0x32, 0xB2, 0x72, 0xF2,
		0x0A, 0x8A, 0x4A, 0xCA, 0x2A, 0xAA, 0x6A, 0xEA, 0x1A, 0x9A, 0x5A, 0xDA, 0x3A, 0xBA, 0x7A, 0xFA,
		0x06, 0x86, 0x46, 0xC6, 0x26, 0xA6, 0x66, 0xE6, 0x16, 0x96, 0x56, 0xD6, 0x36, 0xB6, 0x76, 0xF6,
		0x0E, 0x8E, 0x4E, 0xCE, 0x2E, 0xAE, 0x6E, 0xEE, 0x1E, 0x9E, 0x5E, 0xDE, 0x3E, 0xBE, 0x7E, 0xFE,
		0x01, 0x81, 0x41, 0xC1, 0x21, 0xA1, 0x61, 0xE1, 0x11, 0x91, 0x51, 0xD1, 0x31, 0xB1, 0x71, 0xF1,
		0x09, 0x89, 0x49, 0xC9, 0x29, 0xA9, 0x69, 0xE9, 0x19, 0x99, 0x59, 0xD9, 0x39, 0xB9, 0x79, 0xF9,
		0x05, 0x85, 0x45, 0xC5, 0x25, 0xA5, 0x65, 0xE5, 0x15, 0x95, 0x55, 0xD5, 0x35, 0xB5, 0x75, 0xF5,
		0x0D, 0x8D, 0x4D, 0xCD, 0x2D, 0xAD, 0x6D, 0xED, 0x1D, 0x9D, 0x5D, 0xDD, 0x3D, 0xBD, 0x7D, 0xFD,
		0x03, 0x83, 0x43, 0xC3, 0x23, 0xA3, 0x63, 0xE3, 0x13, 0x93, 0x53, 0xD3, 0x33, 0xB3, 0x73, 0xF3,
		0x0B, 0x8B, 0x4B, 0xCB, 0x2B, 0xAB, 0x6B, 0xEB, 0x1B, 0x9B, 0x5B, 0xDB, 0x3B, 0xBB, 0x7B, 0xFB,
		0x07, 0x87, 0x47, 0xC7, 0x27, 0xA7, 0x67, 0xE7, 0x17, 0x97, 0x57, 0xD7, 0x37, 0xB7, 0x77, 0xF7,
		0x0F, 0x8F, 0x4F, 0xCF, 0x2F, 0xAF, 0x6F, 0xEF, 0x1F, 0x9F, 0x5F, 0xDF, 0x3F, 0xBF, 0x7F, 0xFF
	};
	return BitReverseTable256[dat];
}

static void TP2825B_output(int fd)
{
	if( MUX656_8BIT == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x00, 0x00);
		tp28xx_byte_write(fd, 0x08, 0xf0);
		tp28xx_byte_write(fd, 0x40, 0x00);
		tp28xx_byte_write(fd, 0x4C, 0x40);
		tp28xx_byte_write(fd, 0x4e, 0x05); //port1
		tp28xx_byte_write(fd, 0xf6, 0x00);
		tp28xx_byte_write(fd, 0xf7, 0x00);

	}
	else if( SEP656_8BIT == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x00, 0x00);
		tp28xx_byte_write(fd, 0x08, 0xf0);
		tp28xx_byte_write(fd, 0x40, 0x00);
		//tp28xx_byte_write(fd, 0x4C, 0x33);
		tp28xx_byte_write(fd, 0x4C, 0x1F);
		tp28xx_byte_write(fd, 0x4e, 0x05); //port1
		tp28xx_byte_write(fd, 0xf6, 0x00);
		tp28xx_byte_write(fd, 0xf7, 0x00);
	}
	else if( EMB422_16BIT == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x00, 0x00);
		tp28xx_byte_write(fd, 0x08, 0xf0);
		tp28xx_byte_write(fd, 0x40, 0x00);
		tp28xx_byte_write(fd, 0x4C, 0x40);
		tp28xx_byte_write(fd, 0x4e, 0x0d);
		tp28xx_byte_write(fd, 0xf6, 0x00);
		tp28xx_byte_write(fd, 0xf7, 0x44);

	}
	else if( SEP422_16BIT == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x00, 0x00);
		tp28xx_byte_write(fd, 0x08, 0xf0);
		tp28xx_byte_write(fd, 0x40, 0x00);
		tp28xx_byte_write(fd, 0x4C, 0x43);
		tp28xx_byte_write(fd, 0x4e, 0x0d);
		tp28xx_byte_write(fd, 0xf6, 0x00);
		tp28xx_byte_write(fd, 0xf7, 0x44);
	}

}
static void TP2850_output(int fd)
{

	if( MUX656_8BIT == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x00, 0x00);
		tp28xx_byte_write(fd, 0x08, 0xf0);
		tp28xx_byte_write(fd, 0x40, 0x00);
		tp28xx_byte_write(fd, 0x4C, 0x40);
		tp28xx_byte_write(fd, 0x4e, 0x05); //port1
		tp28xx_byte_write(fd, 0xf6, 0x00);
		tp28xx_byte_write(fd, 0xf7, 0x00);

	}
	else if( SEP656_8BIT == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x00, 0x00);
		tp28xx_byte_write(fd, 0x08, 0xf0);
		tp28xx_byte_write(fd, 0x40, 0x00);
		tp28xx_byte_write(fd, 0x4C, 0x33);
		tp28xx_byte_write(fd, 0x4e, 0x05); //port1
		tp28xx_byte_write(fd, 0xf6, 0x00);
		tp28xx_byte_write(fd, 0xf7, 0x00);
	}
	else if( MIPI_2LANES == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x01, 0xf8);
		tp28xx_byte_write(fd, 0x02, 0x01);
		tp28xx_byte_write(fd, 0x08, 0x03);
		tp28xx_byte_write(fd, 0x20, 0x12);
		tp28xx_byte_write(fd, 0x40, 0x00);
		tp28xx_byte_write(fd, 0x4e, 0x00);

	}

}
static void TP2825B_SYSCLK_V2(int fd)
{
	if(MIPI_2LANES == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x23, 0x02);
		tp28xx_byte_write(fd, 0x13, 0x24);
		tp28xx_byte_write(fd, 0x14, 0x46);
		tp28xx_byte_write(fd, 0x15, 0x09);

		tp28xx_byte_write(fd, 0x25, 0x08);
		tp28xx_byte_write(fd, 0x26, 0x01);
		tp28xx_byte_write(fd, 0x27, 0x0e);

		tp28xx_byte_write(fd, 0x10, 0x88);
		tp28xx_byte_write(fd, 0x10, 0x08);
		tp28xx_byte_write(fd, 0x23, 0x00);
		tp28xx_byte_write(fd, 0x40, 0x00);
	}
	else{
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x13, 0x24);
		tp28xx_byte_write(fd, 0x14, 0x73);
		tp28xx_byte_write(fd, 0x40, 0x00);
	}

}
static void TP2825B_SYSCLK_V1(int fd)
{
	if(MIPI_2LANES == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x23, 0x02);
		tp28xx_byte_write(fd, 0x13, 0x04);
		tp28xx_byte_write(fd, 0x14, 0x46);
		tp28xx_byte_write(fd, 0x15, 0x09);

		tp28xx_byte_write(fd, 0x25, 0x10);
		tp28xx_byte_write(fd, 0x26, 0x02);
		tp28xx_byte_write(fd, 0x27, 0x16);

		tp28xx_byte_write(fd, 0x10, 0x88);
		tp28xx_byte_write(fd, 0x10, 0x08);
		tp28xx_byte_write(fd, 0x23, 0x00);
		tp28xx_byte_write(fd, 0x40, 0x00);
	}
	else{
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x13, 0x04);
		tp28xx_byte_write(fd, 0x14, 0x73);
		tp28xx_byte_write(fd, 0x40, 0x00);
	}


}
static void TP2825B_SYSCLK_V3(int fd)
{
	unsigned char tmp;

	if(MIPI_2LANES == output[0] ){
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x23, 0x02);
		tp28xx_byte_write(fd, 0x13, 0x04);
		tp28xx_byte_write(fd, 0x14, 0x05);
		tp28xx_byte_write(fd, 0x15, 0x04);

		tp28xx_byte_write(fd, 0x25, 0x10);
		tp28xx_byte_write(fd, 0x26, 0x06);
		tp28xx_byte_write(fd, 0x27, 0x16);

		tp28xx_byte_write(fd, 0x10, 0x88);
		tp28xx_byte_write(fd, 0x10, 0x08);
		tp28xx_byte_write(fd, 0x23, 0x00);
		tp28xx_byte_write(fd, 0x40, 0x00);
	}
	else{
		tp28xx_byte_write(fd, 0x40, 0x08);
		tp28xx_byte_write(fd, 0x13, 0x04);
		tp28xx_byte_write(fd, 0x14, 0x73);
		tp28xx_byte_write(fd, 0x40, 0x00);

		if(MUX656_8BIT == output[0] || SEP656_8BIT == output[0])
		{
			tmp = tp28xx_byte_read(fd, 0x35);
			tmp |= 0x40;
			tp28xx_byte_write(fd, 0x35, 0x05);
		}
	}
}
void TP2825B_StartTX(int fd)
{
	unsigned char tmp;
	int i;
	tp28xx_byte_write(fd, 0xB6, 0x01); //clear flag

	tmp = tp28xx_byte_read(fd, 0x6f);
	tmp |= 0x01;
	tp28xx_byte_write(fd, 0x6f, tmp); //TX enable
	tmp &= 0xfe;
	tp28xx_byte_write(fd, 0x6f, tmp); //TX disable

	i = 10;
	while(i--){
		if( 0x01 & tp28xx_byte_read(fd, 0xb6)) break;
		//msleep(20);
        usleep( 20*1000 );
	}

}

static void TP2825B_RX_init(int fd, unsigned char mod)
{

	int i, index=0;
	unsigned char regA7=0x00;
	unsigned char regA8=0x00;

	//regC9~D7
	static const unsigned char PTZ_RX_dat[][15]= {
		{0x00,0x00,0x07,0x08,0x00,0x00,0x04,0x00,0x00,0x60,0x10,0x06,0xbe,0x39,0x27}, //TVI command
		{0x00,0x00,0x07,0x08,0x09,0x0a,0x04,0x00,0x00,0x60,0x10,0x06,0xbe,0x39,0x27}, //TVI burst
		{0x00,0x00,0x06,0x07,0x08,0x09,0x05,0xbf,0x11,0x60,0x0b,0x04,0xf0,0xd8,0x2f}, //ACP1 0.525
		{0x00,0x00,0x06,0x07,0x08,0x09,0x02,0xdf,0x88,0x60,0x10,0x04,0xf0,0xd8,0x17}, //ACP2 0.6
		{0x00,0x00,0x06,0x07,0x08,0x09,0x04,0xec,0xe9,0x60,0x10,0x04,0xf0,0xd8,0x17}, //ACP3 0.35
		{0x00,0x00,0x06,0x07,0x08,0x09,0x03,0x52,0x53,0x60,0x10,0x04,0xf0,0xd8,0x17}  //test
	};

	if(PTZ_RX_TVI_CMD == mod){
		index = 0;
		regA7 = 0x03;
		regA8 = 0x00;
	}
	else if(PTZ_RX_TVI_BURST == mod){
		index = 1;
		regA7 = 0x03;
		regA8 = 0x00;
	}
	else if(PTZ_RX_ACP1 == mod){
		index = 2;
		regA7 = 0x03;
		regA8 = 0x00;
	}
	else if(PTZ_RX_ACP2 == mod){
		index = 3;
		regA7 = 0x27;
		regA8 = 0x0f;
	}
	else if(PTZ_RX_ACP3 == mod){
		index = 4;
		regA7 = 0x27;
		regA8 = 0x0f;
	}
	else if(PTZ_RX_TEST == mod){
		index = 5;
		regA7 = 0x03;
		regA8 = 0x00;
	}

	for(i = 0; i < 15; i++){
		tp28xx_byte_write(fd, 0xc9+i, PTZ_RX_dat[index][i]);
		tp28xx_byte_write(fd, 0xa8, regA8);
		tp28xx_byte_write(fd, 0xa7, regA7);
	}

}
static void TP2825B_PTZ_mode(int fd)
{
	unsigned int tmp, i, index=0;

	static const unsigned char PTZ_reg[12]={
		0x6f,0x70,0x71,0xc0,0xc1,0xc2,0xc3,0xc4,0xc5,0xc6,0xc7,0xc8
	};
	static const unsigned char PTZ_dat[][12]={
		{0x42,0x40,0x00,0x00,0x00,0x0b,0x0c,0x0d,0x0e,0x19,0x78,0x21}, //TVI1.0
		{0x42,0x40,0x00,0x00,0x00,0x0b,0x0c,0x0d,0x0e,0x33,0xf0,0x21}, //TVI2.0
	};

	index = 0;

	for(i = 0; i < 12; i++){
		tp28xx_byte_write(fd, PTZ_reg[i], PTZ_dat[index][i]);
	}

#if 0
	if(PTZ_PIN_TXD == ch){
		tmp = tp28xx_byte_read(fd, 0x6f);
		tmp |= 0x40;
		tp28xx_byte_write(fd, 0x6f, tmp);
	}
	else if(PTZ_PIN_PTZ1 == ch){
		tmp = tp28xx_byte_read(fd, 0xf0);
		tmp &= 0xcf;
		tmp |= 0x10;
		tp28xx_byte_write(fd, 0xf0, tmp);
	}
	else if(PTZ_PIN_PTZ2 == ch){
		tmp = tp28xx_byte_read(fd, 0xf0);
		tmp &= 0xcf;
		tmp |= 0x20;
		tp28xx_byte_write(fd, 0xf0, tmp);
	}
#else
	tmp = tp28xx_byte_read(fd, 0xf0);
	tmp &= 0xcf;
	tmp |= 0x10;
	tp28xx_byte_write(fd, 0xf0, tmp);
#endif
}

static void TP2825B_reset_default(int fd, unsigned char ch)
{
	unsigned int tmp;
	tp28xx_byte_write(fd, 0x07, 0xC0);
	tp28xx_byte_write(fd, 0x0B, 0xC0);
	tmp = tp28xx_byte_read(fd, 0x26);
	tmp &= 0xfe;
	tp28xx_byte_write(fd, 0x26, tmp);
	tmp = tp28xx_byte_read(fd, 0xa7);
	tmp &= 0xfe;
	tp28xx_byte_write(fd, 0xa7, tmp);
	tmp = tp28xx_byte_read(fd, 0x06);
	tmp &= 0xfb;
	tp28xx_byte_write(fd, 0x06, tmp);
}

static void TP2825B_NTSC_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x13);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x40);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0x2d);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x70);
	tp28xx_byte_write(fd, 0x2c, 0x2a);
	tp28xx_byte_write(fd, 0x2d, 0x68);
	tp28xx_byte_write(fd, 0x2e, 0x57);

	tp28xx_byte_write(fd, 0x30, 0x62);
	tp28xx_byte_write(fd, 0x31, 0xbb);
	tp28xx_byte_write(fd, 0x32, 0x96);
	tp28xx_byte_write(fd, 0x33, 0xc0);
	tp28xx_byte_write(fd, 0x35, 0x25);
	tp28xx_byte_write(fd, 0x38, 0x00);
	tp28xx_byte_write(fd, 0x39, 0x04);
	tp28xx_byte_write(fd, 0x3a, 0x32);
	tp28xx_byte_write(fd, 0x3B, 0x26);

	tp28xx_byte_write(fd, 0x18, 0x12);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}
static void TP2825B_PAL_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x13);
	tp28xx_byte_write(fd, 0x0d, 0x51);

	tp28xx_byte_write(fd, 0x20, 0x48);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x37);
	tp28xx_byte_write(fd, 0x23, 0x3f);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0x2d);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x70);
	tp28xx_byte_write(fd, 0x2c, 0x2a);
	tp28xx_byte_write(fd, 0x2d, 0x64);
	tp28xx_byte_write(fd, 0x2e, 0x56);

	tp28xx_byte_write(fd, 0x30, 0x7a);
	tp28xx_byte_write(fd, 0x31, 0x4a);
	tp28xx_byte_write(fd, 0x32, 0x4d);
	tp28xx_byte_write(fd, 0x33, 0xf0);
	tp28xx_byte_write(fd, 0x35, 0x25);
	tp28xx_byte_write(fd, 0x38, 0x00);
	tp28xx_byte_write(fd, 0x39, 0x04);
	tp28xx_byte_write(fd, 0x3a, 0x32);
	tp28xx_byte_write(fd, 0x3B, 0x26);

	tp28xx_byte_write(fd, 0x18, 0x17);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}
static void TP2825B_V1_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x30);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0x2d);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x30);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0xbb);
	tp28xx_byte_write(fd, 0x32, 0x2e);
	tp28xx_byte_write(fd, 0x33, 0x90);
	tp28xx_byte_write(fd, 0x35, 0x05);
	tp28xx_byte_write(fd, 0x38, 0x00);
	tp28xx_byte_write(fd, 0x39, 0x1c);
	tp28xx_byte_write(fd, 0x3a, 0x32);
	tp28xx_byte_write(fd, 0x3B, 0x26);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}
static void TP2825B_V2_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x13);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x30);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0x2d);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x30);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0xbb);
	tp28xx_byte_write(fd, 0x32, 0x2e);
	tp28xx_byte_write(fd, 0x33, 0x90);
	tp28xx_byte_write(fd, 0x35, 0x25);
	tp28xx_byte_write(fd, 0x38, 0x00);
	tp28xx_byte_write(fd, 0x39, 0x18);
	tp28xx_byte_write(fd, 0x3a, 0x32);
	tp28xx_byte_write(fd, 0x3B, 0x26);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}

/////HDA QHD30
static void TP2825B_AQHDP30_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tp28xx_byte_write(fd, 0x15, 0x23);
	tp28xx_byte_write(fd, 0x16, 0x16);
	tp28xx_byte_write(fd, 0x18, 0x32);

	tp28xx_byte_write(fd, 0x20, 0x80);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x36);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2d, 0xa0);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x6a);
	tp28xx_byte_write(fd, 0x32, 0xbe);
	tp28xx_byte_write(fd, 0x33, 0x80);
	tp28xx_byte_write(fd, 0x39, 0x40);
}

/////HDA QHD25
static void TP2825B_AQHDP25_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tp28xx_byte_write(fd, 0x15, 0x23);
	tp28xx_byte_write(fd, 0x16, 0x16);
	tp28xx_byte_write(fd, 0x18, 0x32);

	tp28xx_byte_write(fd, 0x20, 0x80);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x36);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2d, 0xa0);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x6f);
	tp28xx_byte_write(fd, 0x32, 0xb5);
	tp28xx_byte_write(fd, 0x33, 0x80);
	tp28xx_byte_write(fd, 0x39, 0x40);
}

/////HDA QXGA30
static void TP2825B_AQXGAP30_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x00);

	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x90);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0xa0);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x68);
	tp28xx_byte_write(fd, 0x32, 0xbe);
	tp28xx_byte_write(fd, 0x33, 0x80);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x40);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);
}

/////HDA QXGA25
static void TP2825B_AQXGAP25_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x60;
	tp28xx_byte_write(fd, 0x14, tmp);
	tp28xx_byte_write(fd, 0x13, 0x00);

	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x90);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0xa0);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x6c);
	tp28xx_byte_write(fd, 0x32, 0xbe);
	tp28xx_byte_write(fd, 0x33, 0x80);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x40);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);
}


/////HDC QHD30
static void TP2825B_CQHDP30_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x40);
	tp28xx_byte_write(fd, 0x15, 0x13);
	tp28xx_byte_write(fd, 0x16, 0xfa);
	tp28xx_byte_write(fd, 0x18, 0x38);
	tp28xx_byte_write(fd, 0x1c, 0x0c);
	tp28xx_byte_write(fd, 0x1d, 0x80);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x38);

	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xda);

	tp28xx_byte_write(fd, 0x2d, 0x6c);
	tp28xx_byte_write(fd, 0x2e, 0x50);

	tp28xx_byte_write(fd, 0x30, 0x75);
	tp28xx_byte_write(fd, 0x31, 0x39);
	tp28xx_byte_write(fd, 0x32, 0xc0);
	tp28xx_byte_write(fd, 0x33, 0x31);

	tp28xx_byte_write(fd, 0x39, 0x48);
}

/////HDC QHD25
static void TP2825B_CQHDP25_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x40);
	tp28xx_byte_write(fd, 0x15, 0x13);
	tp28xx_byte_write(fd, 0x16, 0xd8);
	tp28xx_byte_write(fd, 0x18, 0x30);
	tp28xx_byte_write(fd, 0x1c, 0x0c);
	tp28xx_byte_write(fd, 0x1d, 0x80);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x38);

	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xda);

	tp28xx_byte_write(fd, 0x2d, 0x6c);
	tp28xx_byte_write(fd, 0x2e, 0x50);

	tp28xx_byte_write(fd, 0x30, 0x75);
	tp28xx_byte_write(fd, 0x31, 0x39);
	tp28xx_byte_write(fd, 0x32, 0xc0);
	tp28xx_byte_write(fd, 0x33, 0x3b);

	tp28xx_byte_write(fd, 0x39, 0x48);
}

///////HDA QHD15
static void TP2825B_AQHDP15_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);
	tp28xx_byte_write(fd, 0x13, 0x00);

	tp28xx_byte_write(fd, 0x20, 0x38);
	tp28xx_byte_write(fd, 0x21, 0x46);

	tp28xx_byte_write(fd, 0x25, 0xfe);
	tp28xx_byte_write(fd, 0x26, 0x01);

	tp28xx_byte_write(fd, 0x2d, 0x44);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x29);
	tp28xx_byte_write(fd, 0x31, 0x68);
	tp28xx_byte_write(fd, 0x32, 0x78);
	tp28xx_byte_write(fd, 0x33, 0x10);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x40);
	tp28xx_byte_write(fd, 0x3a, 0x12);
}

/////HDA QXGA18
static void TP2825B_AQXGAP18_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);
	tp28xx_byte_write(fd, 0x13, 0x00);

	tp28xx_byte_write(fd, 0x15, 0x13);
	tp28xx_byte_write(fd, 0x16, 0x10);
	tp28xx_byte_write(fd, 0x18, 0x68);

	tp28xx_byte_write(fd, 0x20, 0x48);
	tp28xx_byte_write(fd, 0x21, 0x46);
	tp28xx_byte_write(fd, 0x25, 0xfe);
	tp28xx_byte_write(fd, 0x26, 0x05);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2d, 0x52);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x29);
	tp28xx_byte_write(fd, 0x31, 0x65);
	tp28xx_byte_write(fd, 0x32, 0x2b);
	tp28xx_byte_write(fd, 0x33, 0xd0);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x40);
	tp28xx_byte_write(fd, 0x3a, 0x12);
}

/////TVI QHD30/QHD25
static void TP2825B_QHDP30_25_DataSet(int fd)
{
	unsigned char tmp;

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x15, 0x23);
	tp28xx_byte_write(fd, 0x16, 0x1b);
	tp28xx_byte_write(fd, 0x18, 0x38);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x58);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x74);
	tp28xx_byte_write(fd, 0x31, 0x58);
	tp28xx_byte_write(fd, 0x32, 0x9f);
	tp28xx_byte_write(fd, 0x33, 0x60);

	tp28xx_byte_write(fd, 0x35, 0x15);
	tp28xx_byte_write(fd, 0x36, 0xdc);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x48);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);
}

/////TVI 5M20
static void TP2825B_5MP20_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x54);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x74);
	tp28xx_byte_write(fd, 0x31, 0xa7);
	tp28xx_byte_write(fd, 0x32, 0x18);
	tp28xx_byte_write(fd, 0x33, 0x50);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x48);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}

/////HDA 5M20
static void TP2825B_A5MP20_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);
	tp28xx_byte_write(fd, 0x20, 0x80);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x36);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2d, 0xA0);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x77);
	tp28xx_byte_write(fd, 0x32, 0x0e);
	tp28xx_byte_write(fd, 0x33, 0xa0);
	tp28xx_byte_write(fd, 0x39, 0x48);
}

/////TVI 8M15
static void TP2825B_8MP15_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x60);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x58);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x74);
	tp28xx_byte_write(fd, 0x31, 0x59);
	tp28xx_byte_write(fd, 0x32, 0xbd);
	tp28xx_byte_write(fd, 0x33, 0x60);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x48);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}
///////HDA 5M12.5
static void TP2825B_A5MP12_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);
	tp28xx_byte_write(fd, 0x13, 0x00);

	tp28xx_byte_write(fd, 0x20, 0x38);
	tp28xx_byte_write(fd, 0x21, 0x46);

	tp28xx_byte_write(fd, 0x25, 0xfe);
	tp28xx_byte_write(fd, 0x26, 0x01);

	tp28xx_byte_write(fd, 0x2d, 0x44);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x29);
	tp28xx_byte_write(fd, 0x31, 0x68);
	tp28xx_byte_write(fd, 0x32, 0x72);
	tp28xx_byte_write(fd, 0x33, 0xb0);

	tp28xx_byte_write(fd, 0x16, 0x10);
	tp28xx_byte_write(fd, 0x18, 0x1a);
	tp28xx_byte_write(fd, 0x1d, 0xb8);
	tp28xx_byte_write(fd, 0x36, 0xbc);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x40);
	tp28xx_byte_write(fd, 0x3a, 0x12);
}
static void TP2825B_A720P30_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x02);
	tmp |= 0x04;
	tp28xx_byte_write(fd, 0x02, tmp);

	tp28xx_byte_write(fd, 0x0d, 0x70);

	tp28xx_byte_write(fd, 0x20, 0x40);
	tp28xx_byte_write(fd, 0x21, 0x46);

	tp28xx_byte_write(fd, 0x25, 0xfe);
	tp28xx_byte_write(fd, 0x26, 0x01);

	tp28xx_byte_write(fd, 0x2c, 0x3a);
	tp28xx_byte_write(fd, 0x2d, 0x5a);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x9d);
	tp28xx_byte_write(fd, 0x31, 0xca);
	tp28xx_byte_write(fd, 0x32, 0x01);
	tp28xx_byte_write(fd, 0x33, 0xd0);
}
static void TP2825B_A720P25_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x02);
	tmp |= 0x04;
	tp28xx_byte_write(fd, 0x02, tmp);

	tp28xx_byte_write(fd, 0x0d, 0x71);

	tp28xx_byte_write(fd, 0x20, 0x40);
	tp28xx_byte_write(fd, 0x21, 0x46);

	tp28xx_byte_write(fd, 0x25, 0xfe);
	tp28xx_byte_write(fd, 0x26, 0x01);

	tp28xx_byte_write(fd, 0x2c, 0x3a);
	tp28xx_byte_write(fd, 0x2d, 0x5a);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x9e);
	tp28xx_byte_write(fd, 0x31, 0x20);
	tp28xx_byte_write(fd, 0x32, 0x10);
	tp28xx_byte_write(fd, 0x33, 0x90);
}
//bkkim
static void TP2825B_A1080P30_DataSet(int fd)
{
    TRACEF("TP2825B_A1080P30_DataSet*1\n");
//	unsigned char tmp;
//	tmp = tp28xx_byte_read(fd, 0x02);
//	tmp |= 0x04;
//	tp28xx_byte_write(fd, 0x02, tmp);
//
//	tp28xx_byte_write(fd, 0x15, 0x01);
//	tp28xx_byte_write(fd, 0x16, 0xf0);
//
//	tp28xx_byte_write(fd, 0x0d, 0x72);
//
//	tp28xx_byte_write(fd, 0x20, 0x38);
//	tp28xx_byte_write(fd, 0x21, 0x46);
//
//	tp28xx_byte_write(fd, 0x25, 0xfe);
//	tp28xx_byte_write(fd, 0x26, 0x0d);
//
//	tp28xx_byte_write(fd, 0x2c, 0x3a);
//	tp28xx_byte_write(fd, 0x2d, 0x54);
//	tp28xx_byte_write(fd, 0x2e, 0x40);
//
//	tp28xx_byte_write(fd, 0x30, 0xa5);
//	tp28xx_byte_write(fd, 0x31, 0x95);
//	tp28xx_byte_write(fd, 0x32, 0xe0);
//	tp28xx_byte_write(fd, 0x33, 0x60);

    tp28xx_byte_write(fd, 0x02, 0xcc);
    tp28xx_byte_write(fd, 0x0c, 0x03);
    tp28xx_byte_write(fd, 0x0d, 0x72);
    tp28xx_byte_write(fd, 0x15, 0x01);
    tp28xx_byte_write(fd, 0x16, 0xf0);
    tp28xx_byte_write(fd, 0x17, 0x80);
    tp28xx_byte_write(fd, 0x18, 0x29);
    tp28xx_byte_write(fd, 0x19, 0x38);
    tp28xx_byte_write(fd, 0x1a, 0x47);
    tp28xx_byte_write(fd, 0x1c, 0x08);
    tp28xx_byte_write(fd, 0x1d, 0x98);
    tp28xx_byte_write(fd, 0x20, 0x38);
    tp28xx_byte_write(fd, 0x21, 0x46);
    tp28xx_byte_write(fd, 0x22, 0x36);
    tp28xx_byte_write(fd, 0x23, 0x3c);
    tp28xx_byte_write(fd, 0x25, 0xfe);
    tp28xx_byte_write(fd, 0x26, 0x0d);
    tp28xx_byte_write(fd, 0x27, 0x2d);
    tp28xx_byte_write(fd, 0x28, 0x00);
    tp28xx_byte_write(fd, 0x2b, 0x60);
    tp28xx_byte_write(fd, 0x2c, 0x3a);
    tp28xx_byte_write(fd, 0x2d, 0x54);
    tp28xx_byte_write(fd, 0x2e, 0x40);
    tp28xx_byte_write(fd, 0x30, 0xa5);
    tp28xx_byte_write(fd, 0x31, 0x95);
    tp28xx_byte_write(fd, 0x32, 0xe0);
    tp28xx_byte_write(fd, 0x33, 0x60);
    tp28xx_byte_write(fd, 0x35, 0x05);
    tp28xx_byte_write(fd, 0x36, 0xdc);
    tp28xx_byte_write(fd, 0x00, 0x00);
    tp28xx_byte_write(fd, 0x39, 0x1c);
    tp28xx_byte_write(fd, 0x3a, 0x32);
}
static void TP2825B_A1080P25_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x02);
	tmp |= 0x04;
	tp28xx_byte_write(fd, 0x02, tmp);

	tp28xx_byte_write(fd, 0x15, 0x01);
	tp28xx_byte_write(fd, 0x16, 0xf0);

	tp28xx_byte_write(fd, 0x0d, 0x73);

	tp28xx_byte_write(fd, 0x20, 0x3c);
	tp28xx_byte_write(fd, 0x21, 0x46);

	tp28xx_byte_write(fd, 0x25, 0xfe);
	tp28xx_byte_write(fd, 0x26, 0x0d);

	tp28xx_byte_write(fd, 0x2c, 0x3a);
	tp28xx_byte_write(fd, 0x2d, 0x54);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0xa5);
	tp28xx_byte_write(fd, 0x31, 0x86);
	tp28xx_byte_write(fd, 0x32, 0xfb);
	tp28xx_byte_write(fd, 0x33, 0x60);
}
static void TP2825B_1080P60_DataSet(int fd)
{
	unsigned char tmp;

	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x15, 0x03);
	tp28xx_byte_write(fd, 0x16, 0xe2);
	tp28xx_byte_write(fd, 0x17, 0x80);
	tp28xx_byte_write(fd, 0x18, 0x27);
	tp28xx_byte_write(fd, 0x19, 0x38);
	tp28xx_byte_write(fd, 0x1a, 0x47);
	tp28xx_byte_write(fd, 0x1c, 0x08);
	tp28xx_byte_write(fd, 0x1d, 0x96);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x40);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x74);
	tp28xx_byte_write(fd, 0x31, 0x9b);
	tp28xx_byte_write(fd, 0x32, 0xa5);
	tp28xx_byte_write(fd, 0x33, 0xe0);

	//tp28xx_byte_writfdip, 0x35, 0x05);
	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x48);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}
//HDC 8M15
static void TP2825B_C8MP15_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x38);

	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xda);

	tp28xx_byte_write(fd, 0x2d, 0x84);
	tp28xx_byte_write(fd, 0x2e, 0x50);

	tp28xx_byte_write(fd, 0x30, 0x75);
	tp28xx_byte_write(fd, 0x31, 0x39);
	tp28xx_byte_write(fd, 0x32, 0xc0);
	tp28xx_byte_write(fd, 0x33, 0x31);

	tp28xx_byte_write(fd, 0x39, 0x48);
}

/////HDC 8M12
static void TP2825B_C8MP12_DataSet(int fd)
{
	unsigned char tmp;
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x40);
	tp28xx_byte_write(fd, 0x15, 0x23);
	tp28xx_byte_write(fd, 0x16, 0xf8);
	tp28xx_byte_write(fd, 0x18, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x68);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xda);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x84);
	tp28xx_byte_write(fd, 0x2e, 0x50);

	tp28xx_byte_write(fd, 0x30, 0x75);
	tp28xx_byte_write(fd, 0x31, 0x39);
	tp28xx_byte_write(fd, 0x32, 0xc0);
	tp28xx_byte_write(fd, 0x33, 0x32);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x48);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);
}
/////HDA 8M15
static void TP2825B_A8MP15_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp |= 0x40;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tp28xx_byte_write(fd, 0x15, 0x13);
	tp28xx_byte_write(fd, 0x16, 0x74);

	tp28xx_byte_write(fd, 0x20, 0x50);

	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2d, 0x58);
	tp28xx_byte_write(fd, 0x2e, 0x48);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x68);
	tp28xx_byte_write(fd, 0x32, 0x43);
	tp28xx_byte_write(fd, 0x33, 0x00);
	tp28xx_byte_write(fd, 0x39, 0x40);
}
static void TP2825B_1080P50_DataSet(int fd)
{
	unsigned char tmp;

	tp28xx_byte_write(fd, 0x0b, 0xc0);
	tp28xx_byte_write(fd, 0x0c, 0x03);
	tp28xx_byte_write(fd, 0x0d, 0x50);

	tp28xx_byte_write(fd, 0x15, 0x03);
	tp28xx_byte_write(fd, 0x16, 0xe2);
	tp28xx_byte_write(fd, 0x17, 0x80);
	tp28xx_byte_write(fd, 0x18, 0x27);
	tp28xx_byte_write(fd, 0x19, 0x38);
	tp28xx_byte_write(fd, 0x1a, 0x47);
	tp28xx_byte_write(fd, 0x1c, 0x0A);
	tp28xx_byte_write(fd, 0x1d, 0x50);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x84);
	tp28xx_byte_write(fd, 0x22, 0x36);
	tp28xx_byte_write(fd, 0x23, 0x3c);

	tp28xx_byte_write(fd, 0x25, 0xff);
	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xad);
	tp28xx_byte_write(fd, 0x28, 0x00);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2c, 0x0a);
	tp28xx_byte_write(fd, 0x2d, 0x40);
	tp28xx_byte_write(fd, 0x2e, 0x70);

	tp28xx_byte_write(fd, 0x30, 0x74);
	tp28xx_byte_write(fd, 0x31, 0x9b);
	tp28xx_byte_write(fd, 0x32, 0xa5);
	tp28xx_byte_write(fd, 0x33, 0xe0);

	tp28xx_byte_write(fd, 0x38, 0x40);
	tp28xx_byte_write(fd, 0x39, 0x48);
	tp28xx_byte_write(fd, 0x3a, 0x12);
	tp28xx_byte_write(fd, 0x3b, 0x26);

	tp28xx_byte_write(fd, 0x13, 0x00);
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);
}
//HDC 5M20
static void TP2825B_C5MP20_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x15, 0x33);
	tp28xx_byte_write(fd, 0x16, 0x9c);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x38);

	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xda);

	tp28xx_byte_write(fd, 0x2d, 0x74);
	tp28xx_byte_write(fd, 0x2e, 0x50);

	tp28xx_byte_write(fd, 0x30, 0x75);
	tp28xx_byte_write(fd, 0x31, 0x39);
	tp28xx_byte_write(fd, 0x32, 0xc0);
	tp28xx_byte_write(fd, 0x33, 0x30);

	tp28xx_byte_write(fd, 0x39, 0x48);
}
//HDC 6M20
static void TP2825B_C6MP20_DataSet(int fd)
{
	unsigned char tmp;
	tmp = tp28xx_byte_read(fd, 0x14);
	tmp &= 0x9f;
	tp28xx_byte_write(fd, 0x14, tmp);

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x50);
	tp28xx_byte_write(fd, 0x21, 0x86);
	tp28xx_byte_write(fd, 0x22, 0x38);

	tp28xx_byte_write(fd, 0x26, 0x05);
	tp28xx_byte_write(fd, 0x27, 0xda);

	tp28xx_byte_write(fd, 0x2d, 0x74);
	tp28xx_byte_write(fd, 0x2e, 0x50);

	tp28xx_byte_write(fd, 0x30, 0x75);
	tp28xx_byte_write(fd, 0x31, 0x39);
	tp28xx_byte_write(fd, 0x32, 0xc0);
	tp28xx_byte_write(fd, 0x33, 0x30);

	tp28xx_byte_write(fd, 0x39, 0x48);
}


void HDC_QHD_SetData(int fd, unsigned char reg, unsigned int dat)
{

	unsigned int i;
	unsigned char ret=0;
	unsigned char crc=0;
	if( dat > 0xff){
		tp28xx_byte_write(fd, reg + 0 , 0x00);
		tp28xx_byte_write(fd, reg + 1 , 0x07);
		tp28xx_byte_write(fd, reg + 2 , 0xff);
		tp28xx_byte_write(fd, reg + 3 , 0xff);
		tp28xx_byte_write(fd, reg + 4 , 0xfc);
	}
	else{
		for(i = 0; i < 8; i++ ){
			ret >>= 1;
			if(0x80 & dat) {ret |= 0x80; crc +=0x80;}
			dat <<= 1;
		}

		tp28xx_byte_write(fd, reg + 0 , 0x00);
		tp28xx_byte_write(fd, reg + 1 , 0x06);
		tp28xx_byte_write(fd, reg + 2 , ret);
		tp28xx_byte_write(fd, reg + 3 , 0x7f|crc);
		tp28xx_byte_write(fd, reg + 4 , 0xfc);
	}

}

void HDC_SetData(int fd, unsigned char reg, unsigned int dat)
{

	unsigned int i;
	unsigned char ret=0;
	unsigned char crc=0;
	if( dat > 0xff){
		tp28xx_byte_write(fd, reg + 0 , 0x07);
		tp28xx_byte_write(fd, reg + 1 , 0xff);
		tp28xx_byte_write(fd, reg + 2 , 0xff);
		tp28xx_byte_write(fd, reg + 3 , 0xff);
		tp28xx_byte_write(fd, reg + 4 , 0xfc);
	}
	else{
		for(i = 0; i < 8; i++ ){
			ret >>= 1;
			if(0x80 & dat) {ret |= 0x80; crc +=0x80;}
			dat <<= 1;
		}

		tp28xx_byte_write(fd, reg + 0 , 0x06);
		tp28xx_byte_write(fd, reg + 1 , ret);
		tp28xx_byte_write(fd, reg + 2 , 0x7f|crc);
		tp28xx_byte_write(fd, reg + 3 , 0xff);
		tp28xx_byte_write(fd, reg + 4 , 0xfc);
	}

}

void HDA_SetACPV2Data(int fd, unsigned char reg,unsigned char dat)
{
	unsigned int i;
	unsigned int PTZ_pelco=0;

	for(i = 0; i < 8; i++){
		PTZ_pelco <<= 3;

		if(0x80 & dat) PTZ_pelco |= 0x06;
		else PTZ_pelco |= 0x04;

		dat <<= 1;
	}

	tp28xx_byte_write(fd, reg + 0 , (PTZ_pelco>>16)&0xff);
	tp28xx_byte_write(fd, reg + 1 , (PTZ_pelco>>8)&0xff);
	tp28xx_byte_write(fd, reg + 2 , (PTZ_pelco)&0xff);
}
void HDA_SetACPV1Data(int fd, unsigned char reg,unsigned char dat)
{

	unsigned int i;
	unsigned int PTZ_pelco=0;

	for(i = 0; i < 8; i++){
		PTZ_pelco <<= 3;

		if(0x01 & dat){
			PTZ_pelco |= 0x06;
		}
		else{
			PTZ_pelco |= 0x04;
		}

		dat >>= 1;
	}

	tp28xx_byte_write(fd, reg + 0 , (PTZ_pelco>>16)&0xff);
	tp28xx_byte_write(fd, reg + 1 , (PTZ_pelco>>8)&0xff);
	tp28xx_byte_write(fd, reg + 2 , (PTZ_pelco)&0xff);

}

static void tp2802_set_work_mode_1080p25(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_1080p25_raster, 9);
}

static void tp2802_set_work_mode_1080p30(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_1080p30_raster, 9);
}

static void tp2802_set_work_mode_720p25(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_720p25_raster, 9);
}

static void tp2802_set_work_mode_720p30(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_720p30_raster, 9);
}

static void tp2802_set_work_mode_720p50(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_720p50_raster, 9);
}

static void tp2802_set_work_mode_720p60(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_720p60_raster, 9);
}

static void tp2802_set_work_mode_PAL(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_PAL_raster, 9);
}

static void tp2802_set_work_mode_NTSC(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_NTSC_raster, 9);
}
static void tp2802_set_work_mode_3M(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_3M_raster, 9);
}

static void tp2802_set_work_mode_5M(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_5M_raster, 9);
}
static void tp2802_set_work_mode_4M(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_4M_raster, 9);
}
static void tp2802_set_work_mode_3M20(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_3M20_raster, 9);
}
#if 0
static void tp2802_set_work_mode_4M12(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_4M12_raster, 9);
}
#endif
static void tp2802_set_work_mode_6M10(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_6M10_raster, 9);
}
#if 0
static void tp2802_set_work_mode_QHDH30(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QHDH30_raster, 9);
}
static void tp2802_set_work_mode_QHDH25(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QHDH25_raster, 9);
}
#endif
static void tp2802_set_work_mode_QHD15(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QHD15_raster, 9);
}
#if 0
static void tp2802_set_work_mode_QXGAH30(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QXGAH30_raster, 9);
}
static void tp2802_set_work_mode_QXGAH25(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QXGAH25_raster, 9);
}
#endif
static void tp2802_set_work_mode_QHD30(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QHD30_raster, 9);
}
static void tp2802_set_work_mode_QHD25(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QHD25_raster, 9);
}
static void tp2802_set_work_mode_QXGA30(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QXGA30_raster, 9);
}
static void tp2802_set_work_mode_QXGA25(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_QXGA25_raster, 9);
}
static void tp2802_set_work_mode_5M20(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_5M20_raster, 9);
}
#if 0
static void tp2802_set_work_mode_5MH20(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_5MH20_raster, 9);
}
#endif
static void tp2802_set_work_mode_8M15(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_8M15_raster, 9);
}
#if 0
static void tp2802_set_work_mode_8MH15(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_8MH15_raster, 9);
}
#endif
static void tp2802_set_work_mode_8M12(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_8M12_raster, 9);
}
#if 0
static void tp2802_set_work_mode_8MH12(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_8MH12_raster, 9);
}
#endif
static void tp2802_set_work_mode_720p30HDR(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_720p30HDR_raster, 9);
}
static void tp2802_set_work_mode_6M20(int fd)
{
	// Start address 0x15, Size = 9B
	tp2802_write_table(fd, 0x15, tbl_tp2802_6M20_raster, 9);
}

static void TP2825B_Set_REG0X02(int fd, unsigned char data )
{
    TRACEF("** TP2825B_Set_REG0X02\n");
	if(MUX656_8BIT == output[0] || SEP656_8BIT == output[0]){
		tp28xx_byte_write(fd, 0x02, data);
	}
	else{
		tp28xx_byte_write(fd, 0x02, data&0x7f);
	}
}

static void TP2826_C1080P25_DataSet(int fd)
{
	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x50);

	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0x5a);
	tp28xx_byte_write(fd, 0x28, 0x04);

	tp28xx_byte_write(fd, 0x2b, 0x60);

	tp28xx_byte_write(fd, 0x2d, 0x54);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x41);
	tp28xx_byte_write(fd, 0x31, 0x82);
	tp28xx_byte_write(fd, 0x32, 0x27);
	tp28xx_byte_write(fd, 0x33, 0xa2);

}
static void TP2826_C720P25_DataSet(int fd)
{

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x3a);

	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0x5a);
	tp28xx_byte_write(fd, 0x28, 0x04);

	tp28xx_byte_write(fd, 0x2b, 0x60);
	tp28xx_byte_write(fd, 0x2d, 0x36);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x67);
	tp28xx_byte_write(fd, 0x32, 0x6f);
	tp28xx_byte_write(fd, 0x33, 0x33);

}
static void TP2826_C720P50_DataSet(int fd)
{

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x3a);

	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0x5a);
	tp28xx_byte_write(fd, 0x28, 0x04);

	tp28xx_byte_write(fd, 0x2b, 0x60);

	tp28xx_byte_write(fd, 0x2d, 0x42);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x41);
	tp28xx_byte_write(fd, 0x31, 0x82);
	tp28xx_byte_write(fd, 0x32, 0x27);
	tp28xx_byte_write(fd, 0x33, 0xa3);

}
static void TP2826_C1080P30_DataSet(int fd)
{

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x3c);

	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0x5a);
	tp28xx_byte_write(fd, 0x28, 0x04);

	tp28xx_byte_write(fd, 0x2b, 0x60);

	tp28xx_byte_write(fd, 0x2d, 0x4c);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x41);
	tp28xx_byte_write(fd, 0x31, 0x82);
	tp28xx_byte_write(fd, 0x32, 0x27);
	tp28xx_byte_write(fd, 0x33, 0xa4);

}
static void TP2826_C720P30_DataSet(int fd)
{

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x30);

	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0x5a);
	tp28xx_byte_write(fd, 0x28, 0x04);

	tp28xx_byte_write(fd, 0x2b, 0x60);

	tp28xx_byte_write(fd, 0x2d, 0x37);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x48);
	tp28xx_byte_write(fd, 0x31, 0x67);
	tp28xx_byte_write(fd, 0x32, 0x6f);
	tp28xx_byte_write(fd, 0x33, 0x30);

}
static void TP2826_C720P60_DataSet(int fd)
{

	tp28xx_byte_write(fd, 0x13, 0x40);

	tp28xx_byte_write(fd, 0x20, 0x30);

	tp28xx_byte_write(fd, 0x26, 0x01);
	tp28xx_byte_write(fd, 0x27, 0x5a);
	tp28xx_byte_write(fd, 0x28, 0x04);

	tp28xx_byte_write(fd, 0x2b, 0x60);

	tp28xx_byte_write(fd, 0x2d, 0x37);
	tp28xx_byte_write(fd, 0x2e, 0x40);

	tp28xx_byte_write(fd, 0x30, 0x41);
	tp28xx_byte_write(fd, 0x31, 0x82);
	tp28xx_byte_write(fd, 0x32, 0x27);
	tp28xx_byte_write(fd, 0x33, 0xa0);

}

static int tp2802_set_video_mode(int fd, unsigned char mode, unsigned char ch, unsigned char std)
{
	int err=0;
	unsigned int tmp;
    
	switch(mode){
		case TP2802_1080P25:
        TRACEF("** TP2802_1080P25\n");
			tp2802_set_work_mode_1080p25(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			if( STD_HDA == std){
                TRACEF("** STD_HDA\n");
				TP2825B_A1080P25_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
                TRACEF("** STD_HDC\n");
				TP2826_C1080P25_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x15, 0x13);
					tp28xx_byte_write(fd, 0x16, 0x60);
					tp28xx_byte_write(fd, 0x17, 0x80);
					tp28xx_byte_write(fd, 0x18, 0x29);
					tp28xx_byte_write(fd, 0x19, 0x38);
					tp28xx_byte_write(fd, 0x1A, 0x47);
					tp28xx_byte_write(fd, 0x1C, 0x09);
					tp28xx_byte_write(fd, 0x1D, 0x60);
				}
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_1080P30:
			tp2802_set_work_mode_1080p30(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			if( STD_HDA == std){
				TP2825B_A1080P30_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2826_C1080P30_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x15, 0x13);
					tp28xx_byte_write(fd, 0x16, 0x60);
					tp28xx_byte_write(fd, 0x17, 0x80);
					tp28xx_byte_write(fd, 0x18, 0x29);
					tp28xx_byte_write(fd, 0x19, 0x38);
					tp28xx_byte_write(fd, 0x1A, 0x47);
					tp28xx_byte_write(fd, 0x1C, 0x09);
					tp28xx_byte_write(fd, 0x1D, 0x60);
				}
                //test
                TP2825B_A1080P30_DataSet(fd);
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_720P25:
			tp2802_set_work_mode_720p25(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V1_DataSet(fd);
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_720P30:
			tp2802_set_work_mode_720p30(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V1_DataSet(fd);
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_720P50:
			tp2802_set_work_mode_720p50(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V1_DataSet(fd);
			if( STD_HDA == std){
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2826_C720P50_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x15, 0x13);
					tp28xx_byte_write(fd, 0x16, 0x0a);
					tp28xx_byte_write(fd, 0x17, 0x00);
					tp28xx_byte_write(fd, 0x18, 0x19);
					tp28xx_byte_write(fd, 0x19, 0xd0);
					tp28xx_byte_write(fd, 0x1A, 0x25);
					tp28xx_byte_write(fd, 0x1C, 0x06);
					tp28xx_byte_write(fd, 0x1D, 0x7a);
				}
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_720P60:
			tp2802_set_work_mode_720p60(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V1_DataSet(fd);
			if( STD_HDA == std){
				//            TP2826_A720P60_DataSet(chip);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2826_C720P60_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x15, 0x13);
					tp28xx_byte_write(fd, 0x16, 0x08);
					tp28xx_byte_write(fd, 0x17, 0x00);
					tp28xx_byte_write(fd, 0x18, 0x19);
					tp28xx_byte_write(fd, 0x19, 0xd0);
					tp28xx_byte_write(fd, 0x1A, 0x25);
					tp28xx_byte_write(fd, 0x1C, 0x06);
					tp28xx_byte_write(fd, 0x1D, 0x72);
				}
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_720P30V2:
			tp2802_set_work_mode_720p60(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V2_DataSet(fd);
			if( STD_HDA == std){
				TP2825B_A720P30_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2826_C720P30_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x15, 0x13);
					tp28xx_byte_write(fd, 0x16, 0x08);
					tp28xx_byte_write(fd, 0x17, 0x00);
					tp28xx_byte_write(fd, 0x18, 0x19);
					tp28xx_byte_write(fd, 0x19, 0xd0);
					tp28xx_byte_write(fd, 0x1A, 0x25);
					tp28xx_byte_write(fd, 0x1C, 0x06);
					tp28xx_byte_write(fd, 0x1D, 0x72);
				}
			}
			TP2825B_SYSCLK_V2(fd);
			break;

		case TP2802_720P25V2:
			tp2802_set_work_mode_720p50(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V2_DataSet(fd);
			if( STD_HDA == std){
				TP2825B_A720P25_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2826_C720P25_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x15, 0x13);
					tp28xx_byte_write(fd, 0x16, 0x0a);
					tp28xx_byte_write(fd, 0x17, 0x00);
					tp28xx_byte_write(fd, 0x18, 0x19);
					tp28xx_byte_write(fd, 0x19, 0xd0);
					tp28xx_byte_write(fd, 0x1A, 0x25);
					tp28xx_byte_write(fd, 0x1C, 0x06);
					tp28xx_byte_write(fd, 0x1D, 0x7a);
				}
			}
			TP2825B_SYSCLK_V2(fd);
			break;

		case TP2802_PAL:
			tp2802_set_work_mode_PAL(fd);
			TP2825B_Set_REG0X02(fd, 0xCF);
			TP2825B_PAL_DataSet(fd);
			TP2825B_SYSCLK_V2(fd);
			break;

		case TP2802_NTSC:
			tp2802_set_work_mode_NTSC(fd);
			TP2825B_Set_REG0X02(fd, 0xCF);
			TP2825B_NTSC_DataSet(fd);
			TP2825B_SYSCLK_V2(fd);
			break;

		case TP2802_3M18:
			tp2802_set_work_mode_3M(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x16);
			tp28xx_byte_write(fd, 0x36, 0x30);
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_5M12:
			tp2802_set_work_mode_5M(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x17);
			tp28xx_byte_write(fd, 0x36, 0xd0);
			if( STD_HDA == std){
				TP2825B_A5MP12_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_4M15:
			tp2802_set_work_mode_4M(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x16);
			tp28xx_byte_write(fd, 0x36, 0x72);
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_3M20:
			tp2802_set_work_mode_3M20(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x16);
			tp28xx_byte_write(fd, 0x36, 0x72);
			tp28xx_byte_write(fd, 0x2d, 0x26);
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_6M10:
			tp2802_set_work_mode_6M10(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x17);
			tp28xx_byte_write(fd, 0x36, 0xbc);
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_QHD30:
			tp2802_set_work_mode_QHD30(fd);
			TP2825B_Set_REG0X02(fd, 0xD8);
			TP2825B_QHDP30_25_DataSet(fd);
			if( STD_HDA == std){
				TP2825B_AQHDP30_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2825B_CQHDP30_DataSet(fd);
				if(STD_HDC == std){

				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_QHD25:
			tp2802_set_work_mode_QHD25(fd);
			TP2825B_Set_REG0X02(fd, 0xD8);
			TP2825B_QHDP30_25_DataSet(fd);
			if( STD_HDA == std){
				TP2825B_AQHDP25_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2825B_CQHDP25_DataSet(fd);
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_QHD15:
			tp2802_set_work_mode_QHD15(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x15);
			tp28xx_byte_write(fd, 0x36, 0xdc);
			if( STD_HDA == std){
				TP2825B_AQHDP15_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_QXGA18:
			tp2802_set_work_mode_3M(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_V1_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x16);
			tp28xx_byte_write(fd, 0x36, 0x72);
			if( STD_HDA == std){
				TP2825B_AQXGAP18_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V1(fd);
			break;

		case TP2802_QXGA25:
			tp2802_set_work_mode_QXGA25(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			tp28xx_byte_write(fd, 0x35, 0x16);
			tp28xx_byte_write(fd, 0x36, 0x72);
			if( STD_HDA == std){
				TP2825B_AQXGAP25_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_QXGA30:
			tp2802_set_work_mode_QXGA30(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			tp28xx_byte_write(fd, 0x35, 0x16);
			tp28xx_byte_write(fd, 0x36, 0x72);
			if( STD_HDA == std){
				TP2825B_AQXGAP30_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_5M20:
			tp2802_set_work_mode_5M20(fd);
			TP2825B_Set_REG0X02(fd, 0xD8);
			TP2825B_5MP20_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x17);
			tp28xx_byte_write(fd, 0x36, 0xbc);
			if( STD_HDA == std){
				TP2825B_A5MP20_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2825B_C5MP20_DataSet(fd);
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_8M15:
			tp2802_set_work_mode_8M15(fd);
			TP2825B_Set_REG0X02(fd, 0xD8);
			TP2825B_8MP15_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x18);
			tp28xx_byte_write(fd, 0x36, 0xca);
			if( STD_HDA == std){
				TP2825B_A8MP15_DataSet(fd);
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2825B_C8MP15_DataSet(fd);
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_8M12:
			tp2802_set_work_mode_8M12(fd);
			TP2825B_Set_REG0X02(fd, 0xD8);
			TP2825B_8MP15_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x18);
			tp28xx_byte_write(fd, 0x36, 0xca);
			if( STD_HDA == std){
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2825B_C8MP12_DataSet(fd);
				if(STD_HDC == std){
					tp28xx_byte_write(fd, 0x1c, 0x13);
					tp28xx_byte_write(fd, 0x1d, 0x10);
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_1080P60:
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_1080P60_DataSet(fd);
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_1080P50:
			TP2825B_Set_REG0X02(fd, 0xC8);
			TP2825B_1080P50_DataSet(fd);
			TP2825B_SYSCLK_V3(fd);
			break;

		case TP2802_720P14:
			tp2802_set_work_mode_720p30(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V2_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x33);
			tp28xx_byte_write(fd, 0x36, 0x20);
			TP2825B_SYSCLK_V2(fd);
			break;

		case TP2802_720P30HDR:
			tp2802_set_work_mode_720p30HDR(fd);
			TP2825B_Set_REG0X02(fd, 0xCA);
			TP2825B_V2_DataSet(fd);
			tp28xx_byte_write(fd, 0x35, 0x33);
			tp28xx_byte_write(fd, 0x36, 0x39);
			tp28xx_byte_write(fd, 0x2d, 0x28);
			TP2825B_SYSCLK_V2(fd);
			break;

		case TP2802_6M20:
			tp2802_set_work_mode_6M20(fd);
			TP2825B_Set_REG0X02(fd, 0xC8);
			tp28xx_byte_write(fd, 0x35, 0x17);
			tp28xx_byte_write(fd, 0x36, 0xd0);
			if( STD_HDA == std){
			}
			else if(STD_HDC == std || STD_HDC_DEFAULT == std){
				TP2825B_C6MP20_DataSet(fd);
				if(STD_HDC == std){
				}
			}
			TP2825B_SYSCLK_V3(fd);
			break;

		default:
			err = -1;
			break;
	}
	if(TP2802_PAL == mode || TP2802_NTSC == mode ){ //960x480/960x576
#if (CVBS_960H)
		tmp = tp28xx_byte_read(fd, 0x35);
		tmp |= 0x40;
		tp28xx_byte_write(fd, 0x35, tmp);
#endif
	}
	return err;
}


#if 0
static void tp2802_set_reg_page(int fd, unsigned char ch)
{
	switch(ch){
		case MIPI_PAGE:
			tp28xx_byte_write(fd, 0x40, 0x08);
			break;
		default:
			tp28xx_byte_write(fd, 0x40, 0x00);
			break;
	}
}

static void TP28xx_reset_default(int fd, unsigned char ch)
{
	TP2825B_reset_default(fd, ch);
}
#endif

static void tp2802_comm_init(int fd, int videoMode)
{
	unsigned int val;

	if(TP2825B == id[0]){
		TRACEF("TP2825B \n");
		tp28xx_byte_write(fd, 0x40, 0x00); //default Vin1
		tp28xx_byte_write(fd, 0x41, 0x00);
		tp28xx_byte_write(fd, 0x4c, 0x40);
		tp28xx_byte_write(fd, 0x4e, 0x00);
		tp28xx_byte_write(fd, 0x35, 0x25);
		tp28xx_byte_write(fd, 0x3d, 0x60);
		tp28xx_byte_write(fd, 0xf5, 0x10);
		tp28xx_byte_write(fd, 0xfd, 0x80);
		tp28xx_byte_write(fd, 0xfa, 0x03);

		TP2825B_reset_default(fd, VIDEO_PAGE);

        // bkkim
        // org
		//tp2802_set_video_mode(fd, mode, VIDEO_PAGE, STD_TVI);
        tp2802_set_video_mode(fd, mode, VIDEO_PAGE, videoMode);
        
        //tp2802_set_video_mode(fd, mode, VIDEO_PAGE, STD_HDA);

#if (WDT)
		tp28xx_byte_write(fd, 0x26, 0x04);
#endif

		//MUX output
		TP2825B_output(fd);

		TP2825B_RX_init(fd, PTZ_RX_TVI_CMD);
		//soft reset
		val = tp28xx_byte_read(fd, 0x06);
		tp28xx_byte_write(fd, 0x06, 0x80|val);
	}
	else if(TP2850 == id[0]){
		tp28xx_byte_write(fd, 0x40, 0x00); //default Vin1
		tp28xx_byte_write(fd, 0x41, 0x00);
		tp28xx_byte_write(fd, 0x4c, 0x40);
		tp28xx_byte_write(fd, 0x4e, 0x00);
		tp28xx_byte_write(fd, 0x35, 0x25);
		tp28xx_byte_write(fd, 0x3d, 0x60);
		tp28xx_byte_write(fd, 0xf5, 0x10);
		tp28xx_byte_write(fd, 0xfd, 0x80);
		tp28xx_byte_write(fd, 0xfa, 0x03);

		TP2825B_reset_default(fd, VIDEO_PAGE);

		tp2802_set_video_mode(fd, mode, VIDEO_PAGE, STD_TVI);

#if (WDT)
		tp28xx_byte_write(fd, 0x26, 0x04);
#endif

		//MUX output
		TP2850_output(fd);

		TP2825B_RX_init(fd, PTZ_RX_TVI_CMD);
		//soft reset
		val = tp28xx_byte_read(fd, 0x06);
		tp28xx_byte_write(fd, 0x06, 0x80|val);
	}
}

void setPTZCommand(int fd, unsigned char cmd, unsigned char data[4])
{
	unsigned char sum;
	unsigned char packHeader = 0xB5;
	int i = 0;

	TP2825B_PTZ_mode(fd);

	for(i = 0; i < 24; i++)
	{
		tp28xx_byte_write(fd, 0x55+i, 0x00);
	}

	sum = packHeader + cmd + data[0] + data[1] + data[2] + data[3];

	tp28xx_byte_write(fd, 0x56 , 0x02);
	tp28xx_byte_write(fd, 0x57 , packHeader);
	tp28xx_byte_write(fd, 0x58 , 0x00); //device index, don't care
	tp28xx_byte_write(fd, 0x59 , cmd);
	tp28xx_byte_write(fd, 0x5A , data[0]);

	tp28xx_byte_write(fd, 0x5C , 0x02);
	tp28xx_byte_write(fd, 0x5D , data[1]);
	tp28xx_byte_write(fd, 0x5E , data[2]);
	tp28xx_byte_write(fd, 0x5F , data[3]);
	tp28xx_byte_write(fd, 0x60 , sum);

	TP2825B_StartTX(fd);
}

int checkTP2825B(int fd)
{
	int val = 0;
	val = I2CReadReg (fd, TP2825B_DEVICE_ID, 0xfe);
	val <<= 8;
	val += I2CReadReg (fd, TP2825B_DEVICE_ID, 0xff);

	return val;
}

int tp2825b_open()
{
	int fd = -1;
	fd = open(TP2825B_DEVICE_NAME, O_RDWR);
	if(fd<=0){
		TRACE_ERR("TP2825B Device Open Fail\n");
		return fd;
	}
	return fd;
}

int tp2825b_init(int fd,int resolution, int videoMode)
{
	int chipID = 0;
    mode = resolution;
	// ioctl(fd, I2C_SLAVE, TP2825B_DEVICE_ID);

	chipID = checkTP2825B(fd);

	if(TP2825B == chipID){
		TRACEF("Detected TP2825B\n");
	}
	else if(TP2850 == chipID){
		TRACE_ERR("Detected TP2850/TP9950\n");
		return -1;
	}
	else{
		TRACE_ERR("Invalid chip %2x\n", chipID);
		return -1;
	}

	id[0] = chipID;

	tp2802_comm_init(fd, videoMode);

	return 1;
}

void tp2825b_close(int fd)
{
    TRACEF("tp2825b_close**\n");
	close(fd);
}
