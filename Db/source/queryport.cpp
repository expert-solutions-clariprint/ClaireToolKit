//*********************************************************************
//* Db                                                Sylvain Benilan *
//* Copyright (C) 2000 - 2003 xl. All Rights Reserved                 *
//*********************************************************************

#include <claire.h>
#include <Kernel.h>
#include <Core.h>
#include <Db.h>
#include "queryport.h"

int QueryPort::mCursorId = 0;

int QueryPort::SqlLength()
{ 
	return index; 
};

void QueryPort::puts(char* s) {
    	int len = strlen(s);
        while(index+len+1 >= size) increaseBuffer();
        strncpy(mSqlQuery+index,s,len+1);
        index += len; };

int QueryPort::puts(void* data, int ssize)
    	{ while(index+ssize+1 >= size) increaseBuffer();
        memcpy(mSqlQuery+index,data,ssize);
        index += ssize;
        mSqlQuery[index] = 0;
        return ssize; }


void QueryPort::increaseBuffer() {
  int newSize;
  char *newBuffer;
  if(chunck == -1) { // first allocation
  	newSize = 8192;
  	newBuffer = (char*)malloc(newSize*sizeof(char)); }
  else {
  	newSize = size + chunck;
  	newBuffer = (char*)realloc(mSqlQuery, newSize*sizeof(char)); }
  if (newBuffer == NULL) {
  	Cerror(36,_string_("query port (buffer allocation failed)"),0);
  	return; }
  if(chunck == -1) {
  	chunck = 8192;
  	index = 0; }
  mSqlQuery = newBuffer;
  size = newSize;
  if(chunck < 524288) chunck *= 4; // maximum chunck size
 }

void QueryPort::resetQueryBuffer()
{ 
	index = 0;
};


QueryPort::QueryPort()
{   mSqlQuery = 0;
	chunck = -1;
	increaseBuffer();
	newCursorName();
	resetQueryBuffer();
};

char* QueryPort::newCursorName()
{
	char buf[10];
	strcpy(mSqlCursorName,"cursor");
#ifdef CLPC
	strcat(mSqlCursorName, _itoa(mCursorId++, buf, 10));
#else
	snprintf(buf, sizeof(buf), "%d", mCursorId++);
	strcat(mSqlCursorName, buf);
#endif
	return mSqlCursorName;
}


char *getSqlData(Db_Query *self) {
	QueryPort* p = (QueryPort*)self->dbPort;
	return copy_string1(p->mSqlQuery, p->SqlLength());
}

