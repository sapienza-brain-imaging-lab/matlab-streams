classdef MemoryOutputStream < stream.output.OutputStream
    %MEMORYOUTPUTSTREAM Stream for writing to memory buffer
    %   This class implements a binary output stream that writes data to
    %   a dynamically growing uint8 array in memory. It's useful for
    %   accumulating binary data without writing to disk, or for building
    %   data structures that will be written to a file later.
    %
    %   The buffer grows automatically as needed to accommodate new data.
    %
    %   Example:
    %      % Create memory output stream
    %      os = stream.output.MemoryOutputStream();
    %      % Write some data
    %      os.write(uint8([1:100]));
    %      % Get accumulated data
    %      result = os.data;
    %
    %   See also OUTPUTSTREAM, MEMORYINPUTSTREAM
    
	properties (GetAccess = public, SetAccess = private)
		data(1,:)		uint8    % The accumulated output data
	end

	properties (Access = private, Transient)
		fid = -1
	end

	methods (Access = protected)
		function writeData (this, data)
			this.data = [this.data, data(:)'];
		end

		function closeStream (~)
		end
	end
end