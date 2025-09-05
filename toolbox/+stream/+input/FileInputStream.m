classdef FileInputStream < stream.input.InputStream
    %FILEINPUTSTREAM Stream for reading from disk files
    %   This class implements a binary input stream that reads data from a
    %   file on disk. The file is opened lazily (on first read) and supports
    %   random access (seeking to any position).
    %
    %   Example:
    %      % Create a file input stream
    %      fis = stream.input.FileInputStream('data.bin');
    %      % Read some data
    %      data = fis.read(1000);
    %      % Seek back to beginning
    %      fis.cursor = 0;
    %      % Close the stream
    %      fis.close();
    %
    %   See also INPUTSTREAM, FILEOUTPUTSTREAM
    
	properties (GetAccess = public, SetAccess = immutable)
		fileName(1,1)		string      % Full path to the file being read
	end

	properties (GetAccess = private, SetAccess = immutable)
		numBytes
	end

	properties (Access = private, Transient)
		fid = -1
	end

	methods
		function this = FileInputStream (fileName)
			arguments
				fileName(1,1)	string {mustBeNonzeroLengthText}
			end

			d = dir(fileName);
			if isempty(d) || d.isdir
				throwAsCaller(MException('MATLAB:fileread:cannotOpenFile', 'Could not open file %s. No such file or directory.', fileName));
			end

			this.fileName = string(fullfile(d(1).folder, d(1).name));
			this.numBytes = d(1).bytes;
			this.supportRollback = true;
		end
	end

	methods (Access = protected)
		function size = getStreamSize (this)
			size = this.numBytes;
		end

		function num = getCursorPosition (this)
			if this.fid == -1
				num = 0;
			else
				num = ftell(this.fid);
			end
		end

		function setCursorPosition (this, pos)
			openFile(this);
			fseek(this.fid, pos, 'bof');
		end

		function data = readData (this, num)
			openFile(this);
			data = fread(this.fid, num, '*uint8');
		end

		function closeStream (this)
			if this.fid ~= -1
				fclose(this.fid);
			end
		end
	end

	methods (Access = private)
		function openFile (this)
			if this.fid == -1
				this.fid = fopen(this.fileName, 'r');
			end
		end
	end
end