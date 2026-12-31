classdef writer < handle
    %WRITER Binary stream writer handling various output destinations
    %   The writer class provides methods to write binary data to files and
    %   GZ-compressed files. It supports:
    %   * Writing of multiple binary data types
    %   * Configurable endianness (little/big endian)
    %   * Text encoding for character data
    %   * On-the-fly GZ compression
    %
    %   Example:
    %      % Create a writer for a GZ-compressed file
    %      w = stream.writer('output.bin.gz');
    %      % Write array of doubles
    %      w.write(data);
    %      % Close the writer (not strictly necessary)
    %      w.close();
    %
    %   See also READER, GZIP

	properties (GetAccess = public, SetAccess = immutable)
		name(1,1)			string      % Output destination name or path
		compressed(1,1)		logical     % True if output is GZ-compressed
	end

	properties (GetAccess = public, SetAccess = public, Dependent)
		endianness(1,1)		io.constants.Endianness    % Byte order (little/big endian)
		swapBytes(1,1)		logical     % True to swap bytes before writing
		cursor(1,1)			double      % Current position in stream (bytes)
	end

	properties (GetAccess = public, SetAccess = public)
		textEncoding(1,1)	string = "UTF-8"     % Character encoding (e.g., UTF-8, ASCII)
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		open(1,1)			logical
	end

	properties  (GetAccess = private, SetAccess = immutable)
		stream				stream.output.OutputStream = stream.output.FileOutputStream.empty
	end

	properties  (GetAccess = private)
		mustSwapBytes(1,1)	logical = false
	end

	properties  (GetAccess = private, Constant)
		dataTypes = ["char","int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"]
		dataSizes = [1,1,1,2,2,4,4,8,8,4,8]
	end

	methods
		function this = writer (name, outputStream, arg)
            %WRITER Create a new binary stream writer
            %   W = WRITER(NAME) creates a writer for the file specified by NAME
            %
            %   W = WRITER(NAME, OUTPUTSTREAM) uses the specified custom output
            %   stream instead of creating a file stream
            %
            %   W = WRITER(..., Name, Value) specifies additional options using
            %   name-value pair arguments:
            %      'endianness'    - Byte order for writing data
            %      'swapBytes'     - Flag to manually control byte swapping
            %      'textEncoding'  - Character encoding for text data
            %      'compressed'    - Force GZ compression
            %
            %   The writer automatically enables GZ compression for .gz files
			arguments
				name(1,1)				string
				outputStream			stream.output.OutputStream {mustBeScalarOrEmpty} = stream.output.FileOutputStream.empty
				arg.endianness(1,1)		io.constants.Endianness
				arg.swapBytes(1,1)		logical
				arg.textEncoding(1,1)	string
				arg.compressed(1,1)		logical = false
			end

			if isempty(outputStream)
				outputStream = stream.output.FileOutputStream(name);
				name = outputStream.fileName;
			end
			this.name = name;
			this.stream = outputStream;

			compressed = endsWith(this.name, ".gz") || arg.compressed;
			if compressed
				this.stream = stream.output.DeflaterOutputStream(this.stream, header=true);
			end

			if isfield(arg, 'endianness')
				this.endianness	= arg.endianness;
			end
			if isfield(arg, 'swapBytes')
				this.swapBytes	= arg.swapBytes;
			end
			if isfield(arg, 'textEncoding')
				this.textEncoding = arg.textEncoding;
			end
		end

		function e = get.endianness (this)
			e = io.constants.Endianness.Default;
			if this.mustSwapBytes
				e = ~e;
			end
		end

		function set.endianness (this, e)
			this.mustSwapBytes = e ~= io.constants.Endianness.Default;
		end

		function f = get.swapBytes (this)
			f = this.mustSwapBytes;
		end

		function set.swapBytes (this, f)
			this.mustSwapBytes = f;
		end

		function pos = get.cursor (this)
			pos = this.stream.cursor;
		end

		function set.cursor (this, pos)
			this.stream.cursor = pos;
		end

		function o = get.open (this)
			o = this.stream.open;
		end

		function delete (this)
			close(this);
		end
	end

	methods (Access = public, Sealed)
		function write (this, data)
            %WRITE Write data to the binary stream
            %   WRITE(W, DATA) writes the contents of DATA to the stream. DATA
            %   can be:
            %   * A numeric array (any type), written in column order
            %   * A character array
            %   * A scalar string
            %
            %   For numeric data, byte-swapping is performed if needed based on
            %   the endianness setting. For text data, the specified encoding
            %   is used for conversion.
			arguments
				this(1,1)	stream.writer
				data
			end

			data = data(:);
			if ischar(data)
				data = unicode2native(data, this.textEncoding);
			elseif isstring(data) && isscalar(data)
				data = unicode2native(char(data));
			elseif isnumeric(data)
				if this.mustSwapBytes
					data = swapbytes(data);
				end
				data = typecast(data, 'uint8');
			else
				error('stream:writer:data', 'You can only write numeric and string data.');
			end

			write(this.stream, data);
		end

		function close (this)
            %CLOSE Close the stream and release resources
            %   CLOSE(R) closes the underlying stream and releases any system
            %   resources associated with it
            %
            %   Note: The stream is automatically closed when the writer is
            %   deleted, but explicit closing is recommended for large files
			for i=1:numel(this)
				close(this(i).stream);
			end
		end
	end
end