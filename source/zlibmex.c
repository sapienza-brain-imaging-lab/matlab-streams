/* Streaming compression with zlib: see zlibmex.m for its usage */

#include <limits.h>
#include <stdlib.h>
#include <string.h>
#include "mex.h"
#include "zlib/zlib.h"

typedef struct Stream {
	double id;
	int deflating;
	int gzip;
	int ended;            /* At the end of the compressed data, or of a member of a GZIP file */
	z_stream z;
	struct Stream *next;
} Stream;

static Stream *streams = NULL;
static double lastId = 0;

static void closeStream(Stream *s) {
	Stream **p = &streams;
	while (*p != s) p = &(*p)->next;
	*p = s->next;
	if (s->deflating) deflateEnd(&s->z); else inflateEnd(&s->z);
	free(s);
	/* The function cannot be cleared while there are open streams */
	mexUnlock();
}

static mxArray *openStream(int deflating, int gzip) {
	int windowBits = gzip ? 31 : 15;
	int result;
	Stream *s = calloc(1, sizeof(Stream));
	if (!s) mexErrMsgIdAndTxt("stream:zlib:memory", "Out of memory.");
	result = deflating
		? deflateInit2(&s->z, Z_DEFAULT_COMPRESSION, Z_DEFLATED, windowBits, 8, Z_DEFAULT_STRATEGY)
		: inflateInit2(&s->z, windowBits);
	if (result != Z_OK) {
		free(s);
		mexErrMsgIdAndTxt("stream:zlib:memory", "Cannot initialize zlib.");
	}
	s->id = ++lastId;
	s->deflating = deflating;
	s->gzip = gzip;
	s->next = streams;
	streams = s;
	mexLock();
	return mxCreateDoubleScalar(s->id);
}

static Stream *findStream(const mxArray *id) {
	Stream *s;
	for (s = streams; s; s = s->next)
		if (s->id == mxGetScalar(id)) return s;
	mexErrMsgIdAndTxt("stream:zlib:closed", "This stream has been closed.");
	return NULL;
}

static uInt limit(size_t size) {
	return size > UINT_MAX ? UINT_MAX : (uInt)size;
}

/* Gives the buffer to an array, without the unused space */
static mxArray *toArray(Bytef *buffer, size_t count) {
	mxArray *array = mxCreateNumericMatrix(0, 0, mxUINT8_CLASS, mxREAL);
	if (count > 0) {
		mxSetData(array, mxRealloc(buffer, count));
		mxSetM(array, count);
		mxSetN(array, 1);
	} else
		mxFree(buffer);
	return array;
}

static mxArray *inflateData(Stream *s, const Bytef *data, size_t size, double maxCount, size_t *used) {
	size_t capacity = size > 16384 ? 4 * size : 65536;
	size_t count = 0, position = 0;
	Bytef *buffer;

	if (capacity > maxCount) capacity = (size_t)maxCount;
	buffer = mxMalloc(capacity ? capacity : 1);
	while (count < maxCount) {
		uInt in, out;
		int result;
		if (s->ended) {
			if (position == size) break;
			if (!s->gzip || data[position] != 31) {
				/* Not compressed data, such as padding: ignored */
				position = size;
				break;
			}
			inflateReset(&s->z);
			s->ended = 0;
		}
		if (count == capacity) {
			capacity = 2.0 * capacity > maxCount ? (size_t)maxCount : 2 * capacity;
			buffer = mxRealloc(buffer, capacity);
		}
		in = limit(size - position);
		out = limit(capacity - count);
		s->z.next_in = (Bytef *)data + position;
		s->z.avail_in = in;
		s->z.next_out = buffer + count;
		s->z.avail_out = out;
		result = inflate(&s->z, Z_NO_FLUSH);
		position += in - s->z.avail_in;
		count += out - s->z.avail_out;
		if (result == Z_STREAM_END)
			s->ended = 1;
		else if (result == Z_BUF_ERROR)
			break; /* It needs more data */
		else if (result != Z_OK)
			mexErrMsgIdAndTxt("stream:zlib:corrupted", "Invalid compressed data: %s.",
				s->z.msg ? s->z.msg : "unknown error");
	}
	*used = position;
	return toArray(buffer, count);
}

static mxArray *deflateData(Stream *s, const Bytef *data, size_t size, int finish) {
	size_t capacity = size / 2 + 65536;
	size_t count = 0, position = 0;
	Bytef *buffer = mxMalloc(capacity);

	for (;;) {
		uInt in = limit(size - position), out;
		int last = position + in == size;
		int result;
		if (count == capacity) {
			capacity *= 2;
			buffer = mxRealloc(buffer, capacity);
		}
		out = limit(capacity - count);
		s->z.next_in = (Bytef *)data + position;
		s->z.avail_in = in;
		s->z.next_out = buffer + count;
		s->z.avail_out = out;
		result = deflate(&s->z, finish && last ? Z_FINISH : Z_NO_FLUSH);
		position += in - s->z.avail_in;
		count += out - s->z.avail_out;
		if (result == Z_STREAM_ERROR)
			mexErrMsgIdAndTxt("stream:zlib:deflate", "Cannot compress the data.");
		if (finish ? result == Z_STREAM_END : position == size && s->z.avail_out > 0) break;
	}
	return toArray(buffer, count);
}

static void closeAll(void) {
	while (streams) closeStream(streams);
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[]) {
	char command[16];
	Stream *s;

	mexAtExit(closeAll);
	if (nrhs < 2 || mxGetString(prhs[0], command, sizeof(command)) || !mxGetNumberOfElements(prhs[1]))
		mexErrMsgIdAndTxt("stream:zlib:arguments", "Invalid arguments.");

	if (!strcmp(command, "openInflate") || !strcmp(command, "openDeflate")) {
		plhs[0] = openStream(command[4] == 'D', mxGetScalar(prhs[1]) != 0);
		return;
	}

	s = findStream(prhs[1]);
	if (!strcmp(command, "close"))
		closeStream(s);
	else if (nrhs == 5 && !strcmp(command, "inflate") && !s->deflating && mxIsUint8(prhs[2])) {
		size_t size = mxGetNumberOfElements(prhs[2]), used;
		double offset = mxGetScalar(prhs[3]);
		if (!(offset >= 0 && offset <= size))
			mexErrMsgIdAndTxt("stream:zlib:arguments", "Invalid offset.");
		plhs[0] = inflateData(s, (const Bytef *)mxGetData(prhs[2]) + (size_t)offset,
			size - (size_t)offset, mxGetScalar(prhs[4]), &used);
		if (nlhs > 1) plhs[1] = mxCreateDoubleScalar(offset + used);
	} else if (nrhs == 4 && !strcmp(command, "deflate") && s->deflating && mxIsUint8(prhs[2]))
		plhs[0] = deflateData(s, mxGetData(prhs[2]), mxGetNumberOfElements(prhs[2]), mxGetScalar(prhs[3]) != 0);
	else
		mexErrMsgIdAndTxt("stream:zlib:arguments", "Invalid arguments.");
}
