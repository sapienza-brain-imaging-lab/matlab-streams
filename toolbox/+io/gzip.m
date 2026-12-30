classdef gzip
    %GZIP GZIP compression and decompression utilities
    %   This class provides static methods for compressing and decompressing
    %   data using the GZIP (ZLIB) algorithm. It works directly with byte
    %   arrays, allowing in-memory compression/decompression.
    %
    %   Example:
    %      % Compress some data
    %      data = uint8([1:100]);
    %      compressed = io.gzip.deflate(data);
    %      % Decompress it back
    %      original = io.gzip.inflate(compressed);
    %
    %   See also STREAM.READER, STREAM.WRITER, ZIPFILE

	methods (Access = private)
		function this = gzip
		end
	end
	
	methods (Access = public, Static)
		function dat = inflate (dat)
			% io.gzip.inflate    Decompress a stream of bytes in ZLIB format
			%   FORMAT M = io.gzip.inflate(Z)
			%   Z  -  compressed variable to decompress (uint8 vector)
			%   M  -  decompressed output

			id = stream.internal.zlibmex('openInflate', false);
			cleanup = onCleanup(@()stream.internal.zlibmex('close', id));
			dat = stream.internal.zlibmex('inflate', id, typecast(dat(:), 'uint8'), 0, Inf);
		end

		function dat = deflate (dat)
			% io.gzip.deflate  Losslessly compress data in ZLIB format
			%   FORMAT Z = io.gzip.deflate(M)
			%   M  -  byte stream to compress
			%   Z  -  compressed output

			id = stream.internal.zlibmex('openDeflate', false);
			cleanup = onCleanup(@()stream.internal.zlibmex('close', id));
			dat = stream.internal.zlibmex('deflate', id, typecast(dat(:), 'uint8'), true);
		end
	end
end
