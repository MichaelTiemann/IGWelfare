/*=========================================================================
 * igw_md5_mex.c
 * Fast, silent, LP64-safe RFC 1321 MD5 MEX function for MATLAB (no JVM).
 * Adapted from RSA Data Security / Rivest MD5 (mMD5.c) with fixes for:
 *   1. 64-bit macOS/Linux LP64 (uint32_t instead of 8-byte unsigned long)
 *   2. 33-byte NUL-terminated hex output buffer (fixes 32-byte overflow)
 *   3. Direct in-memory byte hashing (char UTF-8 or uint8, no fopen/printf)
 *
 * Compile in MATLAB:
 *   mex -O -outdir src/utils src/utils/igw_md5_mex.c
 *=========================================================================*/
#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include "mex.h"

typedef struct {
    uint32_t state[4];
    uint32_t count[2];
    unsigned char buffer[64];
} MD5_CTX;

#define S11 7
#define S12 12
#define S13 17
#define S14 22
#define S21 5
#define S22 9
#define S23 14
#define S24 20
#define S31 4
#define S32 11
#define S33 16
#define S34 23
#define S41 6
#define S42 10
#define S43 15
#define S44 21

static const unsigned char PADDING[64] = {
    0x80, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0,    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0,    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0,    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
};

#define F(x, y, z) (((x) & (y)) | ((~(x)) & (z)))
#define G(x, y, z) (((x) & (z)) | ((y) & (~(z))))
#define H(x, y, z) ((x) ^ (y) ^ (z))
#define I(x, y, z) ((y) ^ ((x) | (~(z))))

#define ROTATE_LEFT(x, n) (((uint32_t)(x) << (n)) | ((uint32_t)(x) >> (32 - (n))))

#define FF(a, b, c, d, x, s, ac) do { \
    (a) += F((b), (c), (d)) + (x) + (uint32_t)(ac); \
    (a) = ROTATE_LEFT((a), (s)); \
    (a) += (b); \
} while (0)

#define GG(a, b, c, d, x, s, ac) do { \
    (a) += G((b), (c), (d)) + (x) + (uint32_t)(ac); \
    (a) = ROTATE_LEFT((a), (s)); \
    (a) += (b); \
} while (0)

#define HH(a, b, c, d, x, s, ac) do { \
    (a) += H((b), (c), (d)) + (x) + (uint32_t)(ac); \
    (a) = ROTATE_LEFT((a), (s)); \
    (a) += (b); \
} while (0)

#define II(a, b, c, d, x, s, ac) do { \
    (a) += I((b), (c), (d)) + (x) + (uint32_t)(ac); \
    (a) = ROTATE_LEFT((a), (s)); \
    (a) += (b); \
} while (0)

static void Encode(unsigned char *output, const uint32_t *input, size_t len)
{
    size_t i, j;
    for (i = 0, j = 0; j < len; i++, j += 4) {
        output[j]     = (unsigned char)(input[i] & 0xffU);
        output[j + 1] = (unsigned char)((input[i] >> 8) & 0xffU);
        output[j + 2] = (unsigned char)((input[i] >> 16) & 0xffU);
        output[j + 3] = (unsigned char)((input[i] >> 24) & 0xffU);
    }
}

static void MD5Transform(uint32_t state[4], const unsigned char block[64])
{
    uint32_t a = state[0], b = state[1], c = state[2], d = state[3], x[16];
    size_t i, j;

    for (i = 0, j = 0; j < 64; i++, j += 4) {
        x[i] = ((uint32_t)block[j])
             | (((uint32_t)block[j + 1]) << 8)
             | (((uint32_t)block[j + 2]) << 16)
             | (((uint32_t)block[j + 3]) << 24);
    }

    /* Round 1 */
    FF(a, b, c, d, x[ 0], S11, 0xd76aa478U);
    FF(d, a, b, c, x[ 1], S12, 0xe8c7b756U);
    FF(c, d, a, b, x[ 2], S13, 0x242070dbU);
    FF(b, c, d, a, x[ 3], S14, 0xc1bdceeeU);
    FF(a, b, c, d, x[ 4], S11, 0xf57c0fafU);
    FF(d, a, b, c, x[ 5], S12, 0x4787c62aU);
    FF(c, d, a, b, x[ 6], S13, 0xa8304613U);
    FF(b, c, d, a, x[ 7], S14, 0xfd469501U);
    FF(a, b, c, d, x[ 8], S11, 0x698098d8U);
    FF(d, a, b, c, x[ 9], S12, 0x8b44f7afU);
    FF(c, d, a, b, x[10], S13, 0xffff5bb1U);
    FF(b, c, d, a, x[11], S14, 0x895cd7beU);
    FF(a, b, c, d, x[12], S11, 0x6b901122U);
    FF(d, a, b, c, x[13], S12, 0xfd987193U);
    FF(c, d, a, b, x[14], S13, 0xa679438eU);
    FF(b, c, d, a, x[15], S14, 0x49b40821U);

    /* Round 2 */
    GG(a, b, c, d, x[ 1], S21, 0xf61e2562U);
    GG(d, a, b, c, x[ 6], S22, 0xc040b340U);
    GG(c, d, a, b, x[11], S23, 0x265e5a51U);
    GG(b, c, d, a, x[ 0], S24, 0xe9b6c7aaU);
    GG(a, b, c, d, x[ 5], S21, 0xd62f105dU);
    GG(d, a, b, c, x[10], S22, 0x02441453U);
    GG(c, d, a, b, x[15], S23, 0xd8a1e681U);
    GG(b, c, d, a, x[ 4], S24, 0xe7d3fbc8U);
    GG(a, b, c, d, x[ 9], S21, 0x21e1cde6U);
    GG(d, a, b, c, x[14], S22, 0xc33707d6U);
    GG(c, d, a, b, x[ 3], S23, 0xf4d50d87U);
    GG(b, c, d, a, x[ 8], S24, 0x455a14edU);
    GG(a, b, c, d, x[13], S21, 0xa9e3e905U);
    GG(d, a, b, c, x[ 2], S22, 0xfcefa3f8U);
    GG(c, d, a, b, x[ 7], S23, 0x676f02d9U);
    GG(b, c, d, a, x[12], S24, 0x8d2a4c8aU);

    /* Round 3 */
    HH(a, b, c, d, x[ 5], S31, 0xfffa3942U);
    HH(d, a, b, c, x[ 8], S32, 0x8771f681U);
    HH(c, d, a, b, x[11], S33, 0x6d9d6122U);
    HH(b, c, d, a, x[14], S34, 0xfde5380cU);
    HH(a, b, c, d, x[ 1], S31, 0xa4beea44U);
    HH(d, a, b, c, x[ 4], S32, 0x4bdecfa9U);
    HH(c, d, a, b, x[ 7], S33, 0xf6bb4b60U);
    HH(b, c, d, a, x[10], S34, 0xbebfbc70U);
    HH(a, b, c, d, x[13], S31, 0x289b7ec6U);
    HH(d, a, b, c, x[ 0], S32, 0xeaa127faU);
    HH(c, d, a, b, x[ 3], S33, 0xd4ef3085U);
    HH(b, c, d, a, x[ 6], S34, 0x04881d05U);
    HH(a, b, c, d, x[ 9], S31, 0xd9d4d039U);
    HH(d, a, b, c, x[12], S32, 0xe6db99e5U);
    HH(c, d, a, b, x[15], S33, 0x1fa27cf8U);
    HH(b, c, d, a, x[ 2], S34, 0xc4ac5665U);

    /* Round 4 */
    II(a, b, c, d, x[ 0], S41, 0xf4292244U);
    II(d, a, b, c, x[ 7], S42, 0x432aff97U);
    II(c, d, a, b, x[14], S43, 0xab9423a7U);
    II(b, c, d, a, x[ 5], S44, 0xfc93a039U);
    II(a, b, c, d, x[12], S41, 0x655b59c3U);
    II(d, a, b, c, x[ 3], S42, 0x8f0ccc92U);
    II(c, d, a, b, x[10], S43, 0xffeff47dU);
    II(b, c, d, a, x[ 1], S44, 0x85845dd1U);
    II(a, b, c, d, x[ 8], S41, 0x6fa87e4fU);
    II(d, a, b, c, x[15], S42, 0xfe2ce6e0U);
    II(c, d, a, b, x[ 6], S43, 0xa3014314U);
    II(b, c, d, a, x[13], S44, 0x4e0811a1U);
    II(a, b, c, d, x[ 4], S41, 0xf7537e82U);
    II(d, a, b, c, x[11], S42, 0xbd3af235U);
    II(c, d, a, b, x[ 2], S43, 0x2ad7d2bbU);
    II(b, c, d, a, x[ 9], S44, 0xeb86d391U);

    state[0] += a;
    state[1] += b;
    state[2] += c;
    state[3] += d;
    memset(x, 0, sizeof(x));
}

static void MD5Init(MD5_CTX *ctx)
{
    ctx->count[0] = 0U;
    ctx->count[1] = 0U;
    ctx->state[0] = 0x67452301U;
    ctx->state[1] = 0xefcdab89U;
    ctx->state[2] = 0x98badcfeU;
    ctx->state[3] = 0x10325476U;
}

static void MD5Update(MD5_CTX *ctx, const unsigned char *input, size_t inputLen)
{
    size_t i = 0, index, partLen;
    while (inputLen > 0) {
        uint32_t chunk = (inputLen > 0x10000000U) ? 0x10000000U : (uint32_t)inputLen;
        uint32_t bit_add = chunk << 3;
        index = (size_t)((ctx->count[0] >> 3) & 0x3fU);
        ctx->count[0] += bit_add;
        if (ctx->count[0] < bit_add) {
            ctx->count[1]++;
        }
        ctx->count[1] += (chunk >> 29);
        partLen = 64 - index;

        if ((size_t)chunk >= partLen) {
            memcpy(&ctx->buffer[index], input, partLen);
            MD5Transform(ctx->state, ctx->buffer);
            for (i = partLen; i + 63 < (size_t)chunk; i += 64) {
                MD5Transform(ctx->state, &input[i]);
            }
            index = 0;
        } else {
            i = 0;
        }
        memcpy(&ctx->buffer[index], &input[i], (size_t)chunk - i);
        input    += chunk;
        inputLen -= chunk;
    }
}

static void MD5Final(unsigned char digest[16], MD5_CTX *ctx)
{
    unsigned char bits[8];
    size_t index, padLen;

    Encode(bits, ctx->count, 8);
    index  = (size_t)((ctx->count[0] >> 3) & 0x3fU);
    padLen = (index < 56) ? (56 - index) : (120 - index);
    MD5Update(ctx, PADDING, padLen);
    MD5Update(ctx, bits, 8);
    Encode(digest, ctx->state, 16);
    memset(ctx, 0, sizeof(*ctx));
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    MD5_CTX ctx;
    unsigned char digest[16];
    char hex_out[33];
    int i;

    if (nrhs != 1) {
        mexErrMsgIdAndTxt("IGWelfare:igw_md5_mex:nrhs", "One input (char or uint8) required.");
    }
    if (nlhs > 1) {
        mexErrMsgIdAndTxt("IGWelfare:igw_md5_mex:nlhs", "At most one output supported.");
    }

    MD5Init(&ctx);
    if (mxIsChar(prhs[0])) {
        char *utf8 = mxArrayToUTF8String(prhs[0]);
        if (utf8 == NULL) {
            mexErrMsgIdAndTxt("IGWelfare:igw_md5_mex:utf8", "Failed to convert char array to UTF-8.");
        }
        MD5Update(&ctx, (const unsigned char *)utf8, strlen(utf8));
        mxFree(utf8);
    } else if (mxIsUint8(prhs[0]) && !mxIsComplex(prhs[0])) {
        const unsigned char *bytes = (const unsigned char *)mxGetData(prhs[0]);
        size_t nbytes = mxGetNumberOfElements(prhs[0]);
        if (bytes != NULL && nbytes > 0) {
            MD5Update(&ctx, bytes, nbytes);
        }
    } else {
        mexErrMsgIdAndTxt("IGWelfare:igw_md5_mex:type", "Input must be a char array or real uint8 array.");
    }
    MD5Final(digest, &ctx);

    for (i = 0; i < 16; i++) {
        snprintf(hex_out + 2 * i, 3, "%02x", digest[i]);
    }
    hex_out[32] = '\0';
    plhs[0] = mxCreateString(hex_out);
}
