#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#include "fips202.h"

void golden_LOCO_SHA3(int sha3_mode, const uint8_t* input, const size_t inputByteLen, const size_t outputByteLen, uint8_t* output){
    if(sha3_mode == 0){//SHA3-224
        sha3_224(output, input, inputByteLen);
    }else if(sha3_mode == 1){//SHA3-256
        sha3_256(output, input, inputByteLen);
    }else if(sha3_mode == 2){//SHA3-384
        sha3_384(output, input, inputByteLen);
    }else if(sha3_mode == 3){//SHA3-512
        sha3_512(output, input, inputByteLen);
    }else if(sha3_mode == 4){//SHAKE-128
        shake128(output, outputByteLen, input, inputByteLen);
    }else if(sha3_mode == 5){//SHAKE-256
        shake256(output, outputByteLen, input, inputByteLen);
    }
    return;
}

void golden_LOCO_SHAKE(int sha3_mode, const uint8_t* input, const size_t inputByteLen, const size_t outputByteLen, uint8_t* output){
    if(sha3_mode == 0){//SHAKE-128
        shake128(output, outputByteLen, input, inputByteLen);
    }else if(sha3_mode == 1){//SHAKE-256
        shake256(output, outputByteLen, input, inputByteLen);
    }
    return;
}