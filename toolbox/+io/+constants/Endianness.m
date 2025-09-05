classdef Endianness
    %ENDIANNESS Enumeration for byte order in binary data
    %   This enumeration defines the byte ordering (endianness) for reading
    %   and writing multi-byte values in binary streams. Two values are
    %   supported:
    %   * L - Little-endian (least significant byte first)
    %   * B - Big-endian (most significant byte first)
    %
    %   The Default constant property automatically determines the system's
    %   native endianness.
    %
    %   Example:
    %      % Get system's native endianness
    %      native = io.constants.Endianness.Default;
    %      % Create a reader with specific endianness
    %      r = stream.reader('data.bin', 'endianness', io.constants.Endianness.L);
    %
    %   See also STREAM.READER, STREAM.WRITER

	properties
		code        % Single character code ('L' or 'B')
		big         % True for big-endian, false for little-endian
	end
	
	properties (Constant)
		Default = defaultEndianness();
	end
	
	enumeration
		L      ('L', false)
		B      ('B', true)
	end
	
	methods
		function E = Endianness (code, big)
            %ENDIANNESS Create new endianness enumeration value
            %   This constructor is called internally by the enumeration.
            %   Users should use the predefined L and B values.
			E.code = code;
			E.big  = big;
		end
		
		function flag = mustSwap (E)
            %MUSTSWAP Determine if byte swapping is needed
            %   FLAG = MUSTSWAP(E) returns true if the endianness E differs
            %   from the system's native endianness, indicating that byte
            %   swapping is required for correct data interpretation.
			flag = E ~= io.constants.Endianness.Default;
		end
		
		function E = not (E)
            %NOT Invert endianness
            %   ~E returns the opposite endianness (L->B or B->L)
			if E == io.constants.Endianness.L
				E = io.constants.Endianness.B;
			else
				E = io.constants.Endianness.L;
			end
		end
	end
end

function endianness = defaultEndianness
	[~,~,endianness] = computer;
	endianness = io.constants.Endianness(endianness);
end
