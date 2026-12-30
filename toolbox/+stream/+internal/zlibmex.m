%ZLIBMEX Streaming compression and decompression with zlib
%   ID = ZLIBMEX('openInflate', GZIP) starts to decompress data in GZIP or ZLIB format
%   ID = ZLIBMEX('openDeflate', GZIP) starts to compress data in GZIP or ZLIB format
%
%   [DATA, OFFSET] = ZLIBMEX('inflate', ID, COMPRESSED, OFFSET, N) decompresses up to N bytes
%   from an array, after the first OFFSET bytes, and returns how many have been used so far.
%   GZIP data can be made of more members.
%
%   COMPRESSED = ZLIBMEX('deflate', ID, DATA, FINISH) compresses an array. The result can be
%   incomplete until it is called with FINISH = true.
%
%   ZLIBMEX('close', ID) must be called at the end
%
%   Arrays are UINT8, and results are column vectors. See source/build.sh for how to compile it.
