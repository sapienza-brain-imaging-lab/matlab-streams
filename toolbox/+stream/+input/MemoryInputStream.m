classdef MemoryInputStream < stream.input.InputStream
    %MEMORYINPUTSTREAM Stream for reading from memory buffer
    %   This class implements a binary input stream that reads data from
    %   a pre-allocated uint8 array in memory. It provides a streaming
    %   interface to in-memory data, supporting all standard stream
    %   operations including random access.
    %
    %   Example:
    %      % Create stream from uint8 array
    %      data = uint8([1:100]);
    %      is = stream.input.MemoryInputStream(data);
    %      % Read first 10 bytes
    %      chunk = is.read(10);
    %      % Seek back to start
    %      is.cursor = 0;
    %
    %   See also INPUTSTREAM, MEMORYOUTPUTSTREAM
    
	properties (GetAccess = public, SetAccess = immutable)
		data(1,:)	uint8      % The underlying data buffer
	end

	properties (Access = private, Transient)
		pos = 0
	end

	methods
		function this = MemoryInputStream (data)
            %MEMORYINPUTSTREAM Create a new memory-based input stream
            %   IS = MEMORYINPUTSTREAM(DATA) creates a stream that reads
            %   from the specified uint8 array DATA.
            %
            %   The stream supports random access (seeking) to any position
            %   within the buffer. The buffer content cannot be modified
            %   after stream creation.
			this.data = data;
			this.supportRollback = true;
		end
	end

	methods (Access = protected)
		function size = getStreamSize (this)
			size = length(this.data);
		end

		function num = getCursorPosition (this)
			num = this.pos;
		end

		function setCursorPosition (this, pos)
			if pos >= 0 && pos <= length(this.data)
				this.pos = pos;
			end
		end

		function data = readData (this, num)
			if isfinite(num)
				data = this.data(this.pos:(this.pos+num));
				this.pos = this.pos + num;
			else
				data = this.data(this.pos:end);
				this.pos = length(this.data);
			end
		end

		function closeStream (~)
		end
	end
end