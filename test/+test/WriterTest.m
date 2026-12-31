classdef WriterTest < matlab.unittest.TestCase
    %WRITERTEST Test case for stream.writer class
    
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
            % Test basic write operations for different data types
            value = DataType;
            
            writer = stream.writer(testCase.TestFile);
            writer.write(value);
            writer.close();
            
            % Verify written data
            fid = fopen(testCase.TestFile, 'r');
            result = fread(fid, numel(value), "*" + class(value));
            fclose(fid);
            
            testCase.verifyEqual(result, value(:), ...
                'Written data does not match input');
        end
        
        function testMatrix(testCase)
            % Matrices are written in column order
            value = magic(4);
            writer = stream.writer(testCase.TestFile);
            writer.write(value);
            writer.close();

            reader = stream.reader(testCase.TestFile);
            result = reader.readDouble([4 4]);
            reader.close();
            testCase.verifyEqual(result, value);
        end

        function testEndianness(testCase)
            % Test endianness handling
            value = uint16([256 257]);
            
            % Write with swapped bytes
            writer = stream.writer(testCase.TestFile, ...
                'swapBytes', true);
            writer.write(value);
            writer.close();
            
            % Read with system endianness
            fid = fopen(testCase.TestFile, 'r');
            result = fread(fid, 2, '*uint16');
            fclose(fid);
            
            % Verify bytes were swapped
            expected = swapbytes(value);
            testCase.verifyEqual(result, expected(:), ...
                'Endianness handling failed');
        end
        
        function testTextEncoding(testCase)
            % Test text encoding handling
            text = 'Hello';
            
            % Write with UTF-8 encoding
            writer = stream.writer(testCase.TestFile, ...
                'textEncoding', 'UTF-8');
            writer.write(text);
            writer.close();
            
            % Read raw bytes
            fid = fopen(testCase.TestFile, 'r');
            bytes = fread(fid, '*uint8')';
            fclose(fid);
            
            % Convert bytes back to text
            resultText = native2unicode(bytes, 'UTF-8');
            
            testCase.verifyEqual(resultText, text, ...
                'Text encoding failed');
        end
        
        function testCursor(testCase)
            % Test cursor positioning
            writer = stream.writer(testCase.TestFile);
            
            % Write data in chunks
            writer.write(uint8(1:5));
            testCase.verifyEqual(writer.cursor, 5, ...
                'Cursor position incorrect after first write');
            
            writer.write(uint8(6:10));
            testCase.verifyEqual(writer.cursor, 10, ...
                'Cursor position incorrect after second write');
            
            writer.close();
            
            % Verify final file content
            fid = fopen(testCase.TestFile, 'r');
            result = fread(fid, 10, '*uint8');
            fclose(fid);
            
            testCase.verifyEqual(result, uint8(1:10)', ...
                'Final file content incorrect');
        end
    end
end
