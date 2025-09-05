classdef DeflaterOutputStream < stream.output.OutputStream
    %DEFLATEROUTPUTSTREAM Stream for writing ZLIB/GZIP compressed data
    %   This class implements a binary output stream that compresses data
    %   on-the-fly using the ZLIB/GZIP algorithm before writing it to another
    %   output stream. It can create both raw ZLIB streams and GZIP files
    %   with headers.
    %
    %   Example:
    %      % Create a stream for a GZIP file
    %      fos = stream.output.FileOutputStream('data.gz');
    %      os = stream.output.DeflaterOutputStream(fos, 'header', true);
    %      % Write data (will be compressed)
    %      os.write(uint8([1:100]));
    %      % Close to ensure all data is written
    %      os.close();
    %
    %   See also OUTPUTSTREAM, INFLATERINPUTSTREAM, GZIP
    
	properties (GetAccess = public, SetAccess = immutable)
		destination		stream.output.OutputStream = stream.output.FileOutputStream.empty   % Destination stream for compressed data
		hasHeader(1,1)	logical     % True to write a GZIP header
	end

	properties (Access = private)
		headerWritten	= false    % True if GZIP header has been written
		deflaterObject              % Java Deflater object for compression
		deflateMethod              % Cached Java method handle for deflate()
		pipeInput                  % Java PipedInputStream for buffering
		pipeOutput                 % Java PipedOutputStream for buffering
	end

	properties (Access = private, Constant)
		bufferSize = 10*1024*1024  % Write buffer size (10MB)
	end

	methods
		function this = DeflaterOutputStream (stream, arg)
            %DEFLATEROUTPUTSTREAM Create a new compressing output stream
            %   OS = DEFLATEROUTPUTSTREAM(DEST) creates a stream that
            %   compresses data using the ZLIB algorithm before writing to DEST
            %
            %   OS = DEFLATEROUTPUTSTREAM(DEST, 'header', true) creates a
            %   stream that writes data in GZIP format, including a header
            %
            %   The stream is initialized lazily on first write. Compression
            %   is performed in chunks to optimize memory usage.
			arguments
				stream(1,1)		stream.output.OutputStream
				arg.header(1,1)	logical = false
			end

			this.destination = stream;
			this.hasHeader = arg.header;
		end
	end

	methods (Access = protected)
		function writeData (this, data)
			prepareDeflation(this);
			n = length(data);
			chunkDim = min(n, this.bufferSize);
			chunk = [0, chunkDim:chunkDim:n-1, n];
			for i=1:length(chunk)-1
				write(this.deflaterObject, data(chunk(i)+1:chunk(i+1)));
				flushCompressedData(this);
			end
		end

		function closeStream (this)
			if ~isempty(this.deflaterObject)
				this.deflaterObject.finish();
				flushCompressedData(this);
			end
		end
	end

	methods (Access = private)
		function prepareDeflation (this)
			if ~this.headerWritten
				this.pipeOutput = java.io.PipedOutputStream;
				this.pipeInput = java.io.PipedInputStream(this.pipeOutput, this.bufferSize*2);
				if this.hasHeader
					this.deflaterObject = java.util.zip.GZIPOutputStream(this.pipeOutput);
				else
					this.deflaterObject = java.util.zip.DeflaterOutputStream(this.pipeOutput);
				end
				this.deflateMethod = stream.internal.JavaMethod('java.io.PipedInputStream', 'read', '[B', java.lang.Integer.TYPE, java.lang.Integer.TYPE);
				this.headerWritten = true;
			end
		end

		function flushCompressedData (this)
			n = available(this.pipeInput);
			if n > 0
				chunkDim = min(n, this.bufferSize);
				buf = zeros(1, max(chunkDim, 2), 'int8');
				while available(this.pipeInput)
					[count, cdata] = call(this.deflateMethod, this.pipeInput, buf, int32(0), int32(chunkDim));
					if count > 0
						write(this.destination, typecast(cdata(1:count), 'uint8'));
					end
				end
			end
		end
	end
end