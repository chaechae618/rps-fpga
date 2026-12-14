
#define MAX_INPUT_STR_SIZE 128

/*
 * main
 */
char get_cmd();

/*
 * lcd
 */
#ifdef __cplusplus
extern "C" {
#endif
int lcd();
#ifdef __cplusplus
};
#endif

/*
 * touch
 */
int touch();

/*
 * camera
 */
int camera();

/*
 * hdmi
 */
int hdmi();

/*
 * pmod
 */
int pmod();

