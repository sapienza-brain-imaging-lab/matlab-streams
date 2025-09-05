classdef ReaderTest < matlab.unittest.TestCase
    %READERTEST Test case for stream.reader class
    
    properties (TestParameter)
        DataType = struct('uint8', uint8(1:10), ...
                         'int16', int16([-5 0 5]), ...
                         'single', single([1.1 2.2 3.3]), ...
                         'double', [1.1 2.2 3.3]);
    end
    
    properties
        TestFile
    end
    
    methods(TestMethodSetup)
        function createTestFile(testCase)
            testCase.TestFile = [tempname '.bin'];
        end
    end
    
    methods(TestMethodTeardown)
        function deleteTestFile(testCase)
            if exist(testCase.TestFile, 'file')
                delete(testCase.TestFile);
            end
        end
    end
    
    methods(Test)
        function testBasicReadWrite(testCase, DataType)
            % Test basic read/write operations for different data types
            value = DataType;
            fid = fopen(testCase.TestFile, 'w');
            fwrite(fid, value, class(value));
            fclose(fid);
            
            reader = stream.reader(testCase.TestFile);
            result = reader.read(class(value), numel(value));
            reader.close();
            
            testCase.verifyEqual(result, value, ...
                'Read data does not match written data');
        end
        
        function testReadPastEnd(testCase)
            % Test reading beyond end of file throws error
            fid = fopen(testCase.TestFile, 'w');
            fwrite(fid, 1:10, 'uint8');
            fclose(fid);
            
            reader = stream.reader(testCase.TestFile);
            testCase.verifyError(@() reader.readUint8(11), ...
                'stream:input:toosmall');
            reader.close();
        end
        
        function testEndianness(testCase)
            % Test endianness handling
            value = uint16([256 257]);
            
            % Write with system endianness
            fid = fopen(testCase.TestFile, 'w');
            fwrite(fid, value, 'uint16');
            fclose(fid);
            
            % Read with opposite endianness
            reader = stream.reader(testCase.TestFile, ...
                'swapBytes', true);
            result = reader.readUint16(2);
            reader.close();
            
            % Verify bytes were swapped
            expected = swapbytes(value);
            testCase.verifyEqual(result, expected, ...
                'Endianness handling failed');
        end
        
        function testTextEncoding(testCase)
            % Test text encoding handling
            text = 'Hello';
            
            % Write text in UTF-8
            fid = fopen(testCase.TestFile, 'w');
            fwrite(fid, unicode2native(text, 'UTF-8'), 'uint8');
            fclose(fid);
            
            % Read with different encodings
            reader = stream.reader(testCase.TestFile, ...
                'textEncoding', 'UTF-8');
            resultUtf8 = reader.readChar(5);
            reader.close();
            
            reader = stream.reader(testCase.TestFile, ...
                'textEncoding', 'ASCII');
            resultAscii = reader.readChar(5);
            reader.close();
            
            testCase.verifyEqual(resultUtf8, text, ...
                'UTF-8 encoding failed');
            testCase.verifyEqual(resultAscii, text, ...
                'ASCII encoding failed');
        end
        
        function testCursor(testCase)
            % Test cursor positioning
            data = uint8(1:10);
            fid = fopen(testCase.TestFile, 'w');
            fwrite(fid, data);
            fclose(fid);
            
            reader = stream.reader(testCase.TestFile);
            
            % Read first 5 bytes
            first5 = reader.readUint8(5);
            testCase.verifyEqual(first5, data(1:5), ...
                'First 5 bytes read incorrectly');
            
            % Verify cursor position
            testCase.verifyEqual(reader.cursor, 5, ...
                'Cursor position incorrect');
            
            % Read remaining bytes
            last5 = reader.readUint8(5);
            testCase.verifyEqual(last5, data(6:10), ...
                'Last 5 bytes read incorrectly');
            
            reader.close();
        end
    end
end
