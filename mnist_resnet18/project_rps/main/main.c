#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>

#include "main.h"
#include "module.h"
#include "inference.h"

int main ()
{
	DEVICEINIT devInit;

	devInit.pfnVideoNotify = videoCaptureCallback;

	printf("Device Initialize..\r\n");
	deviceInit(&devInit);
	printf("Done\r\n");
	initInference(NULL);

	while(1){
		sleep(1);
	}

	exit(1);
}
