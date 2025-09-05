classdef InflaterInputStream < stream.input.InputStream
    %INFLATERINPUTSTREAM Stream for reading ZLIB/GZIP compressed data
    %   This class implements a binary input stream that decompresses data
    %   from another input stream on-the-fly using the ZLIB/GZIP algorithm.
    %   It can handle both raw ZLIB streams and GZIP files with headers.
    %
    %   Example:
    %      % Create a stream for a GZIP file
    %      fis = stream.input.FileInputStream('data.gz');
    %      is = stream.input.InflaterInputStream(fis, 'header', true);
    %      % Read decompressed data
    %      data = is.read(1000);
    %      % Close the stream
    %      is.close();
    %
    %   See also INPUTSTREAM, DEFLATEROUTPUTSTREAM, GZIP
    
	properties (GetAccess = public, SetAccess = immutable)
		source			stream.input.InputStream = stream.input.FileInputStream.empty   % Source stream containing compressed data
		hasHeader(1,1)	logical     % True if source has a GZIP header
	end

	properties (Access = private, Transient)
		headerRead		= false        % True if GZIP header has been read
		totalSize		= Inf          % Uncompressed data size (from GZIP footer)
		inflaterObject               % Java Inflater object for decompression
		inflateMethod               % Cached Java method handle for inflate()
	end

	properties (Access = private, Constant)
		bufferSize = 10*1024*1024   % Read buffer size (10MB)
	end

	methods
		function this = InflaterInputStream (stream, arg)
            %INFLATERINPUTSTREAM Create a new decompressing input stream
            %   IS = INFLATERINPUTSTREAM(SOURCE) creates a stream that
            %   decompresses data from SOURCE using the ZLIB algorithm
            %
            %   IS = INFLATERINPUTSTREAM(SOURCE, 'header', true) indicates
            %   that SOURCE starts with a GZIP header that should be parsed
            %
            %   The stream is initialized lazily on first read. Note that
            %   compressed streams do not support seeking backwards.
			arguments
				stream(1,1)		stream.input.InputStream
				arg.header(1,1)	logical = false
			end

			this.source = stream;
			this.hasHeader = arg.header;
			this.supportRollback = false;
		end
	end

	methods (Access = protected)
		function size = getStreamSize (this)
			if isinf(this.totalSize) && this.hasHeader && this.source.supportRollback
				pos = this.source.cursor;
				this.source.cursor = this.source.streamSize - 4;
				this.totalSize = double(typecast(read(this.source, 4), 'uint32'));
				this.source.cursor = pos;
			end
			size = this.totalSize;
		end

		function pos = getCursorPosition (this)
			if isempty(this.inflaterObject)
				pos = 0;
			else
				pos = getBytesWritten(this.inflaterObject);
			end
		end

		function setCursorPosition (this, pos)
			prepareInflation(this);
			current = getBytesWritten(this.inflaterObject);
			read(this, pos - current);
		end

		function data = readData (this, numBytes)
			prepareInflation(this);
			[data, count] = decompressData(this, numBytes);
			compressedSize = this.source.streamSize;
			pos = this.source.cursor;
			while count < numBytes && compressedSize - 8 > pos
				compressedBytes = min([numBytes - count - this.inflaterObject.getRemaining(), compressedSize - 8 - pos, this.bufferSize]);
				this.inflaterObject.setInput(read(this.source, compressedBytes));
				[d, c] = decompressData(this, numBytes - count);
				data = [data; d]; %#ok<AGROW>
				count = count + c;
				pos = pos + compressedBytes;
			end
			if isfinite(numBytes) && count < numBytes
				error('stream:input:toosmall', 'Cannot read further: source too small.');
			end
		end

		function closeStream (this)
			if ~isempty(this.inflaterObject)
				this.inflaterObject.end();
			end
		end
	end

	methods (Access = private)
		function [data, count] = decompressData (this, numBytes)
			data = [];
			count = 0;
			buf = zeros(1, min(max(numBytes, 2), this.bufferSize), 'int8');
			while count < numBytes && this.inflaterObject.getRemaining() > 0
				n = min(numBytes - count, length(buf));
				[c, d] = call(this.inflateMethod, this.inflaterObject, buf, int32(0), int32(n));
				if c == 0
					break;
				end
				data = [data; d(1:c)]; %#ok<AGROW>
				count = count + c;
			end
		end

		function prepareInflation (this)
			if ~this.headerRead
				if this.hasHeader
					readGzipHeader(this);
				end
				this.inflaterObject = java.util.zip.Inflater(true);
				this.inflateMethod = stream.internal.JavaMethod('java.util.zip.Inflater', 'inflate', '[B', java.lang.Integer.TYPE, java.lang.Integer.TYPE);
				this.headerRead = true;
			end
		end

		function readGzipHeader (this)
			crc = java.util.zip.CRC32;

			% Read 10-byte header
			header = read(this.source, 10);
			crc.update(header);
			if header(1) ~= 31 || header(2) ~= 139
				error('Bad magic code in GZIP header.');
			end
			if header(3) ~= 8
				error('Error in GZIP header: data not in deflate format.');
			end

			% Read extra header
			if bitget(header(4), 3)		% FEXTRA
				extra = read(this.source, 4);
				crc.update(extra);
				len = uint16(extra(3)) + uint16(extra(4))*255;
				extra = read(this.source, len);
				crc.update(extra);
			end

			% Read file name
			if bitget(header(4), 4)		% FNAME
				byte = 1;
				while byte > 0
					byte = read(this.source, 1);
					crc.update(byte);
				end
			end

			% Read comment
			if bitget(header(4), 5)		% FCOMMENT
				byte = 1;
				while byte > 0
					byte = read(this.source, 1);
					crc.update(byte);
				end
			end

			% Read header CRC
			if bitget(header(4), 2)		% FHCRC
				byte = read(this.source, 2);
				byte = uint16(byte(1)) + uint16(byte(2))*255;
				if byte ~= crc.getValue()
					error('Header CRC value mismatch.');
				end
			end
		end
	end
end