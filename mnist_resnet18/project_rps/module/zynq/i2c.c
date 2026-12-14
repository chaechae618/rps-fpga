#include <stdio.h>
#include <stdint.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <sys/mman.h>

#include <linux/i2c.h>
#include <linux/i2c-dev.h>

#include "module.h"
#include "tracex.h"

char I2CReadReg (int fd, uint8_t dev, uint8_t addr)
{
	int ret;
	int retry;
	struct i2c_rdwr_ioctl_data msgset;
	struct i2c_msg iomsg[2];
	char rbuf[4];

	iomsg[0].addr = dev;
	iomsg[0].flags = I2C_WRITE;
	iomsg[0].buf = (uint8_t *)&addr;
	iomsg[0].len = 1;

	iomsg[1].addr = dev;
	iomsg[1].flags = I2C_READ;
	iomsg[1].buf = (uint8_t *)&rbuf[0];
	iomsg[1].len = 2;

	msgset.msgs = iomsg;
	msgset.nmsgs = 2;

	ret = ioctl(fd, I2C_RDWR, &msgset);

	if(ret < 0)
	{
		for(retry=0; retry <=5; retry++)
		{
			ret = ioctl(fd, I2C_RDWR, &msgset);
			if(ret > 0)
			{
				return (rbuf[0] & 0xFF);
				break;
			}
		}
		printf("I2CReadReg8 error \n");
		return -1;
	}
	else
	{
		return (rbuf[0] & 0xFF);
	}
}

int I2CWriteReg (int fd, uint8_t dev, uint8_t addr, uint8_t reg )
{
	int ret;
	int retry;
	struct i2c_rdwr_ioctl_data msgset;
	struct i2c_msg iomsg[1];
	uint8_t reg_addr[4];

	reg_addr[0] = addr;
	reg_addr[1] = reg;

	iomsg[0].addr = dev;
	iomsg[0].flags = I2C_WRITE;
	iomsg[0].buf = &reg_addr[0];
	iomsg[0].len = 2;

	msgset.msgs = iomsg;
	msgset.nmsgs = 1;

	ret = ioctl(fd, I2C_RDWR, &msgset);

	if(ret < 0)
	{
		for(retry=0; retry <=5; retry++)
		{
			ret = ioctl(fd, I2C_RDWR, &msgset);
			if(ret > 0)
			{
				return 1;
				break;
			}
		}
		printf("I2CWriteReg8 error \n");
		return -1;
	}
	else
	{
		return 1;
	}
}

int I2CRead(int fd, uint8_t dev, unsigned char addr[], uint8_t reg[], int count )
{
	int ret;
	int retry;
	struct i2c_rdwr_ioctl_data msgset;
	struct i2c_msg iomsg[2];

	iomsg[0].addr = dev;
	iomsg[0].flags = I2C_WRITE;
	iomsg[0].buf = (uint8_t *)&addr[0];
	iomsg[0].len = 2;

	iomsg[1].addr = dev;
	iomsg[1].flags = I2C_READ;
	iomsg[1].buf = (uint8_t *)&reg[0];
	iomsg[1].len = count;

	msgset.msgs = iomsg;
	msgset.nmsgs = 2;

	ret = ioctl(fd, I2C_RDWR, &msgset);

	if(ret < 0)
	{
		for(retry=0; retry <=5; retry++)
		{
			ret = ioctl(fd, I2C_RDWR, &msgset);
			if(ret > 0)
			{
				return 1;
				break;
			}
		}
		printf("I2CReadReg error 0x%x\n", msgset.msgs[1].buf[0]);
		return -1;
	}
	else
	{
		return 1;
	}
}


int I2CWrite(int fd, uint8_t dev, unsigned char addr[], uint8_t reg[], int count )
{
	int ret;
	int retry;
	struct i2c_rdwr_ioctl_data msgset;
	struct i2c_msg iomsg[2];

	iomsg[0].addr = dev;
	iomsg[0].flags = I2C_WRITE;
	iomsg[0].buf = &addr[0];
	iomsg[0].len = 2;

	iomsg[1].addr = dev;
	iomsg[1].flags = I2C_WRITE;
	iomsg[1].buf = &reg[0];
	iomsg[1].len = count+1;

	msgset.msgs = iomsg;
	msgset.nmsgs = 2;

	ret = ioctl(fd, I2C_RDWR, &msgset);

	if(ret < 0)
	{
		for(retry=0; retry <=5; retry++)
		{
			ret = ioctl(fd, I2C_RDWR, &msgset);
			if(ret > 0)
			{
				return 1;
				break;
			}
		}
		printf("I2CWrite error \n");
		return -1;
	}
	else
	{
		return 1;
	}
}

