classdef reader < handle
	%READER Binary stream reader handling various input sources
	%   The reader class provides methods to read binary data from files,
	%   GZ-compressed files, ZIP entries, and Java input streams. It supports:
	%   * Reading of multiple binary data types
	%   * Configurable endianness (little/big endian)
	%   * Text encoding for character data
	%   * Automatic handling of compressed streams
	%
	%   Example:
	%      % Create a reader for a GZ-compressed file
	%      r = stream.reader('data.bin.gz');
	%      % Read 100 double values
	%      data = r.readDouble(100);
	%      % Close the reader (not strictly necessary)
	%      r.close();
	%
	%   See also WRITER, GZIP, ZIPFILE

	properties (GetAccess = public, SetAccess = immutable)
		name(1,1)			string      % Input source name or path
		compressed(1,1)		logical     % True if input is GZ-compressed
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		streamSize(1,1)		double      % Total size of uncompressed data in bytes
	end

	properties (GetAccess = public, SetAccess = public)
		textEncoding(1,1)	string = "UTF-8"     % Character encoding (e.g., UTF-8, ASCII)
	end

	properties (GetAccess = public, SetAccess = public, Dependent)
		endianness(1,1)		io.constants.Endianness    % Byte order (little/big endian)
		swapBytes(1,1)		logical     % True to swap bytes during reading
		cursor(1,1)			double      % Current position in stream (bytes)
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		open(1,1)			logical
	end

	properties  (GetAccess = private, SetAccess = immutable)
		stream				stream.input.InputStream = stream.input.FileInputStream.empty
	end

	properties  (GetAccess = private)
		mustSwapBytes(1,1)	logical = false
	end

	properties  (GetAccess = private, Constant)
		dataTypes = ["char","int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"]
		dataSizes = [1,1,1,2,2,4,4,8,8,4,8]
	end

	methods
		function this = reader (name, inputStream, arg)
			%READER Create a new binary stream reader
			%   R = READER(NAME) creates a reader for the file specified by NAME
			%
			%   R = READER(NAME, INPUTSTREAM) uses the specified custom input stream
			%   instead of creating a file stream
			%
			%   R = READER(..., Name, Value) specifies additional options using
			%   name-value pair arguments:
			%      'endianness'    - Byte order for reading data
			%      'swapBytes'     - Flag to manually control byte swapping
			%      'textEncoding'  - Character encoding for text data
			%      'compressed'    - Force treating stream as compressed
			%
			%   The reader automatically detects GZ compression from file extension.
			arguments
				name(1,1)				string
				inputStream				stream.input.InputStream {mustBeScalarOrEmpty} = stream.input.FileInputStream.empty
				arg.endianness(1,1)		io.constants.Endianness
				arg.swapBytes(1,1)		logical
				arg.textEncoding(1,1)	string
				arg.compressed(1,1)		logical = false
			end

			if isempty(inputStream)
				inputStream = stream.input.FileInputStream(name);
				name = inputStream.fileName;
			end
			this.name = name;
			this.stream = inputStream;

			compressed = endsWith(this.name, ".gz") || arg.compressed;
			if compressed
				this.stream = stream.input.InflaterInputStream(this.stream, header=true);
			end

			if isfield(arg, 'endianness')
				this.endianness	= arg.endianness;
			end
			if isfield(arg, 'swapBytes')
				this.swapBytes = arg.swapBytes;
			end
			if isfield(arg, 'textEncoding')
				this.textEncoding = arg.textEncoding;
			end
		end

		function siz = get.streamSize (this)
			siz = this.stream.streamSize;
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
		function data = readChar (this, siz)
			%READCHAR Read character data from the stream
			%   DATA = READCHAR(R) reads character data until end of stream
			%
			%   DATA = READCHAR(R, N) reads N characters
			%
			%   DATA = READCHAR(R, [M,N,...]) reads characters into array of
			%   specified dimensions
			%
			%   Characters are decoded using the specified textEncoding
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'char', 1, siz);
		end

		function data = readUint8 (this, siz)
			%READUINT8 Read unsigned 8-bit integers from the stream
			%   DATA = READUINT8(R) reads uint8 values until end of stream
			%
			%   DATA = READUINT8(R, N) reads N values
			%
			%   DATA = READUINT8(R, [M,N,...]) reads values into array of
			%   specified dimensions
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'uint8', 1, siz);
		end

		function data = readInt8 (this, siz)
			%READINT8 Read signed 8-bit integers from the stream
			%   DATA = READINT8(R) reads int8 values until end of stream
			%
			%   DATA = READINT8(R, N) reads N values
			%
			%   DATA = READINT8(R, [M,N,...]) reads values into array of
			%   specified dimensions
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'int8', 1, siz);
		end

		function data = readUint16 (this, siz)
			%READUINT16 Read unsigned 16-bit integers from the stream
			%   DATA = READUINT16(R) reads uint16 values until end of stream
			%
			%   DATA = READUINT16(R, N) reads N values
			%
			%   DATA = READUINT16(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'uint16', 2, siz);
		end

		function data = readInt16 (this, siz)
			%READINT16 Read signed 16-bit integers from the stream
			%   DATA = READINT16(R) reads int16 values until end of stream
			%
			%   DATA = READINT16(R, N) reads N values
			%
			%   DATA = READINT16(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'int16', 2, siz);
		end

		function data = readUint32 (this, siz)
			%READUINT32 Read unsigned 32-bit integers from the stream
			%   DATA = READUINT32(R) reads uint32 values until end of stream
			%
			%   DATA = READUINT32(R, N) reads N values
			%
			%   DATA = READUINT32(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'uint32', 4, siz);
		end

		function data = readInt32 (this, siz)
			%READINT32 Read signed 32-bit integers from the stream
			%   DATA = READINT32(R) reads int32 values until end of stream
			%
			%   DATA = READINT32(R, N) reads N values
			%
			%   DATA = READINT32(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'int32', 4, siz);
		end

		function data = readUint64 (this, siz)
			%READUINT64 Read unsigned 64-bit integers from the stream
			%   DATA = READUINT64(R) reads uint64 values until end of stream
			%
			%   DATA = READUINT64(R, N) reads N values
			%
			%   DATA = READUINT64(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'uint64', 8, siz);
		end

		function data = readInt64 (this, siz)
			%READINT64 Read signed 64-bit integers from the stream
			%   DATA = READINT64(R) reads int64 values until end of stream
			%
			%   DATA = READINT64(R, N) reads N values
			%
			%   DATA = READINT64(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'int64', 8, siz);
		end

		function data = readSingle (this, siz)
			%READSINGLE Read single-precision floating point values
			%   DATA = READSINGLE(R) reads single values until end of stream
			%
			%   DATA = READSINGLE(R, N) reads N values
			%
			%   DATA = READSINGLE(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'single', 4, siz);
		end

		function data = readDouble (this, siz)
			%READDOUBLE Read double-precision floating point values
			%   DATA = READDOUBLE(R) reads double values until end of stream
			%
			%   DATA = READDOUBLE(R, N) reads N values
			%
			%   DATA = READDOUBLE(R, [M,N,...]) reads values into array of
			%   specified dimensions
			%
			%   Values are byte-swapped if needed based on endianness setting
			arguments
				this(1,1)		stream.reader
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			data = readTypedData(this, 'double', 8, siz);
		end

		function data = read (this, dataType, siz)
			%READ Read binary data of specified type from stream
			%   DATA = READ(R, DATATYPE) reads data of type DATATYPE until end
			%   of stream. DATATYPE can be one of: 'char', 'int8', 'uint8',
			%   'int16', 'uint16', 'int32', 'uint32', 'int64', 'uint64',
			%   'single', 'double'
			%
			%   DATA = READ(R, DATATYPE, N) reads N elements
			%
			%   DATA = READ(R, DATATYPE, [M,N,...]) reads data into array of
			%   specified dimensions
			%
			%   Data is automatically byte-swapped if needed based on endianness
			arguments
				this(1,1)		stream.reader
				dataType(1,1)	string {mustBeMember(dataType, ["char","int8","uint8","int16","uint16","int32","uint32","int64","uint64","single","double"])}
				siz(1,:)		double {mustBeInteger, mustBePositive} = []
			end

			dataSize = this.dataSizes(this.dataTypes == dataType);
			data = readTypedData(this, dataType, dataSize, siz);
		end

		function skip (this, numBytes)
			%SKIP Skip ahead in the stream by specified number of bytes
			%   SKIP(R, N) advances the stream position by N bytes
			%
			%   This is useful for skipping over unwanted data in the stream
			%   without reading it into memory
			arguments
				this(1,1)		stream.reader
				numBytes(1,1)	double {mustBeInteger, mustBeNonnegative}
			end

			if numBytes > 0
				this.stream.cursor = this.stream.cursor + numBytes;
			end
		end

		function close (this)
			%CLOSE Close the stream and release resources
			%   CLOSE(R) closes the underlying stream and releases any system
			%   resources associated with it
			%
			%   Note: The stream is automatically closed when the reader is
			%   deleted, but explicit closing is recommended for large files
			for i=1:numel(this)
				close(this(i).stream);
			end
		end
	end

	methods (Access = private)
		function data = readTypedData (this, dataType, dataSize, siz)
			if isempty(siz)
				num = Inf;
			elseif isscalar(siz)
				num = siz;
				siz = [1, siz];
			else
				num = prod(siz);
			end

			n = num * dataSize;
			data = read(this.stream, n);
			if isfinite(n) && length(data) < n
				error('stream:input:toosmall', 'Cannot read further: source too small.');
			end

			if strcmp(dataType, 'char')
				data = native2unicode(data, this.textEncoding);
			else
				data = typecast(data, dataType);
			end
			if this.mustSwapBytes && dataSize > 1
				data = swapbytes(data);
			end

			if isempty(siz)
				data = data(:)';
			else
				data = reshape(data, siz);
			end
		end
	end
end