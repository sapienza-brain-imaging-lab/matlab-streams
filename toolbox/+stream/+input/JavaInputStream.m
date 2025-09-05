classdef JavaInputStream < stream.input.InputStream
    %JAVAINPUTSTREAM Wrapper for Java InputStream objects
    %   This class provides a MATLAB stream interface for any Java
    %   InputStream object. It allows reading binary data from Java sources
    %   using the same interface as other streams in this package.
    %
    %   The stream handles large data reads by automatically chunking them
    %   to avoid Java heap space issues.
    %
    %   Example:
    %      % Create from a Java InputStream (e.g., from a ZIP entry)
    %      jis = zipFile.getInputStream(entry);
    %      is = stream.input.JavaInputStream(jis, entry.getSize());
    %      % Read data
    %      data = is.read(1000);
    %      % Close stream
    %      is.close();
    %
    %   See also INPUTSTREAM, FILEINPUTSTREAM
    
	properties (Access = private, Transient)
		stream              % The underlying Java InputStream
		len                % Total length of data available in stream
		cursorPos = 0      % Current position in stream
	end

	properties (Access = private, Constant)
		bufferSize = 100000000
	end

	methods (Access = public)
		function this = JavaInputStream (stream, len)
            %JAVAINPUTSTREAM Create a new Java stream wrapper
            %   IS = JAVAINPUTSTREAM(JSTREAM, LEN) creates a stream wrapper
            %   for the Java InputStream JSTREAM. LEN specifies the total
            %   number of bytes available in the stream.
            %
            %   The stream must be a valid java.io.InputStream object.
            %   Note that Java streams do not support seeking backwards.
			arguments
				stream(1,1)
				len(1,1)	double {mustBeInteger, mustBePositive}
			end

			mustBeA(stream, 'java.io.InputStream');
			this.stream = stream;
			this.len = len;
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
			pos = this.cursorPos;
		end

		function setCursorPosition (this, pos)
			read(this, pos - this.cursorPos);
			this.cursorPos = pos;
		end

		function data = readData (this, numBytes)
			available = this.len - this.cursorPos;
			if isfinite(numBytes)
				if available < numBytes
				error('stream:input:toosmall', 'Cannot read further: source too small.');
				end
			else
				numBytes = available;
			end

			% Split data reads into chunks of not more than 100MB at a time
			% (Java heap is limited)
			chunkSize	= this.bufferSize;
			numChunks	= floor(numBytes / chunkSize);
			chunkSize	= [repmat(chunkSize, 1, numChunks), numBytes - chunkSize * numChunks];

			data = cell(size(chunkSize));
			for i=1:length(chunkSize)
				data{i} = org.apache.commons.io.IOUtils.toByteArray(this.stream, chunkSize(i));
				this.cursorPos = this.cursorPos + chunkSize(i);
			end
			data = cat(1, data{:});
		end

		function closeStream (this)
			try %#ok<TRYNC>
				close(this.stream);
			end
		end
	end
end
