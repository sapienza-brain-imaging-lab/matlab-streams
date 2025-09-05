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
			% io.gzip.inflate    Decompress gzipped stream of bytes
			%   FORMAT M = io.gzip.inflate(Z)
			%   Z  -  compressed variable to decompress (uint8 vector)
			%   M  -  decompressed output
			
			% Carefully tested, but no warranty; use at your own risk.
			% Michael Kleder, Nov 2005
			% Modified by Guillaume Flandin, May 2008
			
			outputStream = java.io.ByteArrayOutputStream();
			inflater = java.util.zip.InflaterOutputStream(outputStream);
			write(inflater, typecast(dat(:),'uint8'));
			close(inflater);
			dat = typecast(outputStream.toByteArray,'uint8');
			close(outputStream);
		end
		
		function dat = deflate (dat)
			% io.gzip.deflate  Losslessly compress data using gzip
			%   FORMAT Z = io.gzip.deflate(M)
			%   M  -  byte stream to compress
			%   Z  -  compressed output
			
			% This function uses the public domain ZLIB Deflater algorithm.
			% Carefully tested, but no warranty; use at your own risk.
			% Michael Kleder, Nov 2005
			% Modified by Guillaume Flandin, May 2008
			
			outputStream = java.io.ByteArrayOutputStream();
			deflater = java.util.zip.DeflaterOutputStream(outputStream);
			write(deflater, typecast(dat(:),'uint8'));
			close(deflater);
			dat = typecast(outputStream.toByteArray,'uint8');
			close(outputStream);
		end
	end
end