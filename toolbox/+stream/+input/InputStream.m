classdef InputStream < handle
    %INPUTSTREAM Abstract base class for all input streams
    %   This class defines the common interface for all input streams in the
    %   stream package. It provides the basic functionality for reading bytes
    %   from a stream and managing the stream's state.
    %
    %   Subclasses must implement the following abstract methods:
    %   * getStreamSize     - Get total size of stream in bytes
    %   * getCursorPosition - Get current position in stream
    %   * setCursorPosition - Set current position in stream
    %   * readData         - Read specified number of bytes
    %   * closeStream      - Close the underlying stream
    %
    %   See also OUTPUTSTREAM, FILEINPUTSTREAM, JAVAINPUTSTREAM
    
	properties (GetAccess = public, SetAccess = private)
		open(1,1)		logical = true     % True if stream is open and ready for reading
	end
	
	properties (GetAccess = public, SetAccess = private, Dependent)
		streamSize(1,1)			double      % Total size of stream in bytes
	end

	properties (GetAccess = public, SetAccess = public, Dependent)
		cursor(1,1)				double      % Current position in stream
	end

	properties (GetAccess = public, SetAccess = protected)
		supportRollback(1,1)	logical = false     % True if stream supports backward seeking
	end

	methods
		function siz = get.streamSize (this)
			siz = getStreamSize(this);
		end

		function num = get.cursor (this)
			num = getCursorPosition(this);
		end

		function set.cursor (this, position)
			errorIfClosed(this);
			current = getCursorPosition(this);
			if position < current && ~this.supportRollback
				error('stream:input:rollback', 'Cannot move the stream cursor backward.');
			end
			if position ~= current
				setCursorPosition(this, position);
			end
		end

		function delete (this)
			close(this);
		end
	end

	methods (Access = public, Sealed)
		function data = read (this, num)
            %READ Read bytes from the stream
            %   DATA = READ(S) reads all remaining bytes from the stream
            %
            %   DATA = READ(S, N) reads up to N bytes from the stream
            %
            %   The data is returned as a uint8 column vector. If the stream
            %   is closed or N is 0, an empty array is returned.
			arguments
				this(1,1)	stream.input.InputStream
				num(1,1)	double {mustBeNonnegative} = Inf
			end

			errorIfClosed(this);
			if isfinite(num)
				mustBeInteger(num);
			end
			if num > 0
				data = readData(this, num);
			else
				data = uint8.empty;
			end
		end

		function close (this)
            %CLOSE Close the stream and release resources
            %   CLOSE(S) closes the stream and releases any system resources
            %   associated with it. The stream cannot be used after closing.
            %
            %   This method is called automatically when the stream is deleted.
			if this.open
				closeStream(this);
				this.open = false;
			end
		end
	end

	methods (Access = private)
		function errorIfClosed (this)
			if ~this.open
				error("stream:output:closed", 'This stream has been closed.');
			end
		end
	end

	methods (Access = protected, Abstract)
		size = getStreamSize (this)
		pos = getCursorPosition (this)
		setCursorPosition (this, pos)
		data = readData (this, num)
		closeStream (this)
	end
end
