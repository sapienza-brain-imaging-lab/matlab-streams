classdef FileOutputStream < stream.output.OutputStream
    %FILEOUTPUTSTREAM Stream for writing to disk files
    %   This class implements a binary output stream that writes data to
    %   a file on disk. The file is created or overwritten on first write,
    %   and data is written sequentially.
    %
    %   The stream uses lazy initialization - the file is not actually
    %   opened until the first write operation.
    %
    %   Example:
    %      % Create file output stream
    %      fos = stream.output.FileOutputStream('output.bin');
    %      % Write some data
    %      fos.write(uint8([1:100]));
    %      % Close to ensure all data is written
    %      fos.close();
    %
    %   See also OUTPUTSTREAM, FILEINPUTSTREAM
    
	properties (GetAccess = public, SetAccess = immutable)
		fileName(1,1)		string    % Full path to the output file
	end

	properties (Access = private, Transient)
		fid = -1
	end

	methods
		function this = FileOutputStream (fileName)
            %FILEOUTPUTSTREAM Create a new file output stream
            %   FOS = FILEOUTPUTSTREAM(FILENAME) creates a stream that will
            %   write to the file specified by FILENAME. If the file exists,
            %   it will be overwritten when the first write occurs.
            %
            %   The file is not actually opened until the first write
            %   operation, allowing for deferred file creation.
			arguments
				fileName(1,1)	string {mustBeNonzeroLengthText}
			end

			this.fileName = fileName;
		end
	end

	methods (Access = protected)
		function writeData (this, data)
			if this.fid == -1
				this.fid = fopen(this.fileName, 'w');
			end
			fwrite(this.fid, data, 'uint8');
		end

		function closeStream (this)
			if this.fid ~= -1
				fclose(this.fid);
			end
		end
	end
end