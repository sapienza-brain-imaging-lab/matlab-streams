classdef GzipTest < matlab.unittest.TestCase
	properties
		file
		data
	end

	methods (TestMethodSetup)
		function createData (this)
			fixture = this.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
			this.file = fullfile(fixture.Folder, "data.bin");
			% More than the buffers of the streams
			state = rng(1);
			this.addTeardown(@()rng(state));
			this.data = uint8(mod(cumsum(randi([-3 3], 1, 25e6)), 256));
		end
	end

	methods (Test)
		function readsFilesOfOthers (this)
			writeFile(this.file, this.data);
			gzip(this.file);
			reader = stream.reader(this.file + ".gz");
			this.verifyEqual(reader.streamSize, numel(this.data));
			this.verifyEqual(readUint8(reader), this.data);
			this.verifyEqual(reader.cursor, numel(this.data));
		end

		function othersReadFiles (this)
			writer = stream.writer(this.file + ".gz");
			write(writer, this.data(1:10));
			write(writer, this.data(11:end));
			close(writer);
			gunzip(this.file + ".gz");
			this.verifyEqual(readFile(this.file), this.data);
		end

		function readsInPieces (this)
			writeGzip(this.file + ".gz", this.data);
			reader = stream.reader(this.file + ".gz");
			for i=0:999
				this.assertEqual(readUint8(reader, 7), this.data(i*7 + (1:7)));
			end
			reader.cursor = 20e6;
			this.verifyEqual(readUint8(reader, 5), this.data(20e6 + (1:5)));
			this.verifyEqual(readUint8(reader), this.data(20e6+6:end));
			this.verifyError(@()readUint8(reader, 1), 'stream:input:toosmall');
		end

		function readsMoreMembers (this)
			writeGzip(this.file + ".1.gz", this.data(1:1000));
			writeGzip(this.file + ".2.gz", this.data(1001:5000));
			writeFile(this.file + ".gz", [readFile(this.file + ".1.gz"), readFile(this.file + ".2.gz"), zeros(1, 100, 'uint8')]);
			reader = stream.reader(this.file + ".gz");
			this.verifyEqual(readUint8(reader), this.data(1:5000));
		end

		function streamsAreIndependent (this)
			writeGzip(this.file + ".1.gz", this.data(1:1e6));
			writeGzip(this.file + ".2.gz", this.data(1e6+1:2e6));
			a = stream.reader(this.file + ".1.gz");
			b = stream.reader(this.file + ".2.gz");
			this.verifyEqual([readUint8(a, 10); readUint8(b, 10)], [this.data(1:10); this.data(1e6 + (1:10))]);
			close(a);
			this.verifyEqual(readUint8(b), this.data(1e6+11:2e6));
		end

		function damagedFilesAreRefused (this)
			writeGzip(this.file + ".gz", this.data(1:1e5));
			bytes = readFile(this.file + ".gz");
			bytes(end-6) = bitxor(bytes(end-6), 1);		% Checksum
			writeFile(this.file + ".gz", bytes);
			reader = stream.reader(this.file + ".gz");
			this.verifyError(@()readUint8(reader), 'stream:zlib:corrupted');
			writeFile(this.file + ".gz", this.data(1:100));
			reader = stream.reader(this.file + ".gz");
			this.verifyError(@()readUint8(reader), 'stream:zlib:corrupted');
		end

		function compressesInMemory (this)
			values = typecast(this.data(1:8e6), 'double');
			compressed = io.gzip.deflate(values);
			this.verifyLessThan(numel(compressed), 8e6);
			this.verifyEqual(io.gzip.inflate(compressed), this.data(1:8e6)');
			this.verifyEqual(io.gzip.inflate(io.gzip.deflate(uint8.empty)), zeros(0, 0, 'uint8'));
			this.verifyError(@()io.gzip.inflate(this.data(1:100)), 'stream:zlib:corrupted');
		end
	end
end

function writeGzip (file, data)
	writer = stream.writer(file);
	write(writer, data);
	close(writer);
end

function writeFile (file, data)
	fid = fopen(file, 'w');
	fwrite(fid, data);
	fclose(fid);
end

function data = readFile (file)
	fid = fopen(file);
	data = fread(fid, [1 Inf], '*uint8');
	fclose(fid);
end
