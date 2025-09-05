classdef OutputStream < handle
    %OUTPUTSTREAM Abstract base class for all output streams
    %   This class defines the common interface for all output streams in the
    %   stream package. It provides the basic functionality for writing bytes
    %   to a stream and managing the stream's state.
    %
    %   Subclasses must implement the following abstract methods:
    %   * writeData    - Write bytes to the stream
    %   * closeStream  - Close the underlying stream
    %
    %   The stream maintains its current position and automatically advances
    %   it after each write operation. Setting the cursor beyond the current
    %   position will pad the stream with zeros.
    %
    %   See also INPUTSTREAM, FILEOUTPUTSTREAM, DEFLATEROUTPUTSTREAM
    
	properties (GetAccess = public, SetAccess = private)
		open(1,1)		logical = true     % True if stream is open and ready for writing
	end

	properties (GetAccess = public, SetAccess = public, Dependent)
		cursor(1,1)		double      % Current position in stream
	end

	properties (Access = private)
		prCursor		= 0          % Internal cursor position tracking
	end

	methods
		function num = get.cursor (this)
			num = this.prCursor;
		end

		function set.cursor (this, position)
			errorIfClosed(this);
			if position < this.prCursor
				error('stream:input:rollback', 'Cannot move the stream cursor backward.');
			end
			if position > this.prCursor
				write(this, zeros(position - this.prCursor, 1));
			end
		end

		function delete (this)
			close(this);
		end
	end

	methods (Access = public, Sealed)
		function write (this, data)
            %WRITE Write bytes to the stream
            %   WRITE(S, DATA) writes the bytes in DATA to the stream.
            %   DATA must be a uint8 column vector.
            %
            %   The stream's cursor is automatically advanced by the number
            %   of bytes written. If the stream is closed, an error occurs.
			arguments
				this(1,1)	stream.output.OutputStream
				data(:,1)	uint8
			end

			errorIfClosed(this);
			writeData(this, data);
			this.prCursor = this.prCursor + length(data);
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
		writeData (this, data)
		closeStream (this)
	end
end