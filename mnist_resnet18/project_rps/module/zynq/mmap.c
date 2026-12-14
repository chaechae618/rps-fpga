
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/types.h>

#include "tracex.h"
#include "module.h"

void reg_write(void *base, unsigned int offset, unsigned int value)
{
	*((volatile unsigned *)(((uint8_t*)base) + offset)) = value;
}

unsigned int reg_read(void *base, unsigned int offset)
{
	return *((volatile unsigned *)(((uint8_t*)base) + offset));
}

int mem_open()
{
	int fd = -1;
	fd = open(MEM_DEVICE_NAME, O_RDWR|O_SYNC);
	if(fd < 0){
		return fd;
	}
	return fd;
}

void *create_mmap(int size, int fd, int base_addr)
{
	void *pMEM;
	pMEM = (uint32_t *)mmap(0, size, PROT_READ|PROT_WRITE, MAP_SHARED, fd, base_addr);
	if(pMEM == MAP_FAILED){
		TRACE_ERR("mmap fail\n");
		return NULL;
	}

	return pMEM;
}

void *create_mmap_overlay(void* virtualAddress, int size, int fd, int base_addr)
{
	void *pMEM;
	pMEM = (uint16_t *)mmap(virtualAddress, size, PROT_READ|PROT_WRITE, MAP_SHARED, fd, base_addr);
	if(pMEM == MAP_FAILED){
		TRACE_ERR("mmap fail\n");
		return NULL;
	}

	return pMEM;
}

void free_mmap(void *pMEM, int fd, int size)
{
	if(pMEM != NULL){
		munmap(pMEM, size);
	}

	if(fd > 0){
		close(fd);
	}
}

void mem_close(int fd)
{
	close(fd);
}
