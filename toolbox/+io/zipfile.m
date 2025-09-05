classdef zipfile < handle
    %ZIPFILE Reader for ZIP archive files
    %   Provides access to entries within a ZIP archive file, allowing
    %   individual entries to be read as streams without extracting the
    %   entire archive.
    %
    %   Example:
    %      % Open a ZIP file
    %      z = io.zipfile('data.zip');
    %      % List all entries
    %      disp(z.entries)
    %      % Create a reader for a specific entry
    %      r = z.reader('file.txt');
    %      % Read the contents
    %      data = r.read('char');
    %      r.close();
    %
    %   See also STREAM.READER, GZIP

	properties (GetAccess = public, SetAccess = immutable)
		fileName            % Full path to the ZIP file
		entries            % Array of entry names in the ZIP file
	end

	properties (GetAccess = private, SetAccess = immutable)
		zipFileObject
	end

	methods
		function this = zipfile (fileName)
            %ZIPFILE Create a new ZIP file reader
            %   Z = ZIPFILE(FILENAME) creates a reader for the ZIP file
            %   specified by FILENAME. The file must exist and be a valid
            %   ZIP archive.
            %
            %   Throws an error if the file cannot be opened or is not
            %   a valid ZIP archive.
			arguments
				fileName(1,1)	string {mustBeFile}
			end

			this.fileName = fileName;
			try
				this.zipFileObject = java.util.zip.ZipFile(this.fileName);
			catch
				throwAsCaller(MException('zipfile:cantopen', "Cannot open ZIP file '%s'.", this.fileName));
			end
			n = this.zipFileObject.size;
			enumeration = this.zipFileObject.entries;
			this.entries = strings(n,1);
			for i=1:n
				this.entries(i) = string(enumeration.nextElement.getName);
			end
		end
	end

	methods (Access = public)
		function reader = reader (this, entry, arg)
            %READER Create a stream reader for a ZIP entry
            %   R = READER(Z, ENTRY) creates a stream reader for the specified
            %   entry in the ZIP file. ENTRY must be one of the names listed
            %   in Z.entries.
            %
            %   R = READER(Z, ENTRY, Name, Value) specifies additional options:
            %      'endianness'    - Byte order for reading data (defaults to the current
			%                        platform endianness)
            %      'swapBytes'     - Swap bytes relative to the current platform endianness
			%                        (default: false)
            %      'textEncoding'  - Character encoding for text data
            %      'compressed'    - Treat the entry as compressed (default: true if
			%                        the entry has the GZ extension, false otherwise)
            %
            %   The returned reader can be used like any stream.reader object.
            %   Remember to close the reader when finished.
            %
            %   See also STREAM.READER
			arguments
				this(1,1)				io.zipfile
				entry(1,1)				string
				arg.endianness(1,1)		io.constants.Endianness
				arg.swapBytes(1,1)		logical
				arg.textEncoding(1,1)	string
				arg.compressed(1,1)		logical = false
			end

			if ~any(this.entries == entry)
				error('io:zipfile:nosuchentry', "No entry '%s' in this zipfile.", entry);
			end
			zipEntry = this.zipFileObject.getEntry(entry);
			inputStream = this.zipFileObject.getInputStream(zipEntry);
			inputStream = stream.input.JavaInputStream(inputStream, zipEntry.getSize());
			arg = namedargs2cell(arg);
			reader = stream.reader(this.fileName + "/" + entry, inputStream, arg{:});
		end
	end
end