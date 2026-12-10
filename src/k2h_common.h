/*
 * K2HASH
 *
 * Copyright 2015 Yahoo Japan Corporation.
 *
 * K2HASH is key-valuew store base libraries.
 * K2HASH is made for the purpose of the construction of
 * original KVS system and the offer of the library.
 * The characteristic is this KVS library which Key can
 * layer. And can support multi-processing and multi-thread,
 * and is provided safely as available KVS.
 *
 * For the full copyright and license information, please view
 * the license file that was distributed with this source code.
 *
 * AUTHOR:   Taku Ishihara
 * CREATE:   Tue 10 Mar 2015
 * REVISION:
 */

#ifndef K2H_COMMON_H
#define K2H_COMMON_H

//---------------------------------------------------------
// common headers
//---------------------------------------------------------
#include <k2hash/k2hash.h>
#include <k2hash/k2hdbg.h>
#include <k2hash/k2hshm.h>
#include <k2hash/k2hsubkeys.h>
#include <k2hash/k2hqueue.h>
#include <k2hash/k2hutil.h>

#include <napi.h>
#include <string>
#include <iostream>
#include <map>

//
// Utility
// Strip only the trailing NUL terminator, while keeping any embedded NUL characters within
// the specified length.
//
#include <cstddef>

inline std::size_t K2hStringLength(const char* data, std::size_t length)
{
	if(!data || 0 == length){
		return 0;
	}
	while(0 < length && '\0' == data[length - 1]){
		--length;
	}
	return length;
}

#endif

/*
 * Local variables:
 * tab-width: 4
 * c-basic-offset: 4
 * End:
 * vim600: noexpandtab sw=4 ts=4 fdm=marker
 * vim<600: noexpandtab sw=4 ts=4
 */
