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
		inflater		= []			% Identifier for zlibmex, after the first read
		position		= 0				% Number of decompressed bytes read so far
		totalSize		= Inf			% Uncompressed data size (from GZIP footer)
		compressed		= zeros(0, 1, 'uint8')	% Data read from the source...
		offset			= 0				% ...and how many bytes of them have been used
	end

	properties (Access = private, Constant)
		minBufferSize	= 64*1024		% Compressed bytes read at a time from the source
		maxBufferSize	= 10*1024*1024
	end

	methods
		function this = InflaterInputStream (stream, arg)
            %INFLATERINPUTSTREAM Create a new decompressing input stream
            %   IS = INFLATERINPUTSTREAM(SOURCE) creates a stream that
            %   decompresses data from SOURCE using the ZLIB algorithm
            %
            %   IS = INFLATERINPUTSTREAM(SOURCE, 'header', true) indicates
            %   that SOURCE is in GZIP format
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
			pos = this.position;
		end

		function setCursorPosition (this, pos)
			read(this, pos - this.position);
		end

		function data = readData (this, numBytes)
			if isempty(this.inflater)
				this.inflater = stream.internal.zlibmex('openInflate', this.hasHeader);
			end
			chunks = {};
			count = 0;
			while count < numBytes
				if this.offset == length(this.compressed)
					readSource(this, numBytes - count);
				end
				[chunk, this.offset] = stream.internal.zlibmex('inflate', this.inflater, this.compressed, this.offset, numBytes - count);
				if isempty(chunk) && isempty(this.compressed)
					break;
				end
				chunks{end+1} = chunk; %#ok<AGROW>
				count = count + length(chunk);
				this.position = this.position + length(chunk);
			end
			if isfinite(numBytes) && count < numBytes
				error('stream:input:toosmall', 'Cannot read further: source too small.');
			end
			data = vertcat(zeros(0, 1, 'uint8'), chunks{:});
		end

		function closeStream (this)
			if ~isempty(this.inflater)
				stream.internal.zlibmex('close', this.inflater);
			end
		end
	end

	methods (Access = private)
		function readSource (this, numBytes)
			% Empty at the end of the source
			numBytes = min(max(numBytes, this.minBufferSize), this.maxBufferSize);
			numBytes = min(numBytes, this.source.streamSize - this.source.cursor);
			this.compressed = read(this.source, numBytes);
			this.offset = 0;
		end
	end
end
