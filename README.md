# MATLAB Streaming I/O Toolbox

A MATLAB toolbox for efficient streaming I/O operations with built-in support for data compression and decompression. This toolbox provides a unified interface for reading and writing binary data from various sources, including compressed files.

## Key Features

- **Binary Streaming**: Efficient binary data reading and writing with full control over data types
- **Compression Support**: Native handling of GZIP and ZIP files
- **Unified Interface**: Consistent API across different data sources
- **Memory Efficient**: Chunked processing for large files
- **Endianness Flexibility**: Support for both little-endian and big-endian
- **Java Integration**: Wrapper for Java streams

## Installation

1. Download the toolbox (`.mltbx` file) from the `release` folder
2. Open the `.mltbx` file in MATLAB to install
3. Alternatively, add the `toolbox` folder to your MATLAB path

## Basic Usage

### Reading from Files

```matlab
% Create a reader for a binary file
reader = stream.reader('data.bin');

% Read specific data types
integers = reader.readInt32(100);    % Read 100 32-bit integers
doubles = reader.readDouble([10 10]); % Read 10x10 matrix of doubles
```

### Writing to Files

```matlab
% Create a writer for a binary file
writer = stream.writer('output.bin');

% Write data
writer.write(uint8([1:100]));  % Write byte array
writer.write(3.14159);         % Write double
```

### Working with Compressed Files

```matlab
% Reading from GZIP file
reader = stream.reader('data.gz');
data = reader.readDouble();

% Writing with GZIP compression
writer = stream.writer('output.gz');
writer.write(data);

% Reading from ZIP file
zip = io.zipfile('archive.zip');
reader = zip.reader('internal_file.dat');
data = reader.read('double');
```

## Documentation

For more information, refer to:
- `doc/GettingStarted.mlx` file for a quick start guide
- Built-in MATLAB help (e.g., `help stream.reader`)
- Individual class documentation for specific details

## System Requirements

- MATLAB R2024b or later
- Java Runtime Environment (JRE), only for ZIP files and Java streams

## Project Structure

```
toolbox/
├── +io/             # I/O utilities (GZIP, ZIP)
├── +stream/         # Core streaming classes
│   ├── +input/      # Input streams
│   └── +output/     # Output streams
└── doc/             # Documentation
source/              # Source code of the MEX files
```

GZIP files are read and written by `stream.internal.zlibmex`, a MEX file made with [zlib](https://zlib.net).
`source/build.sh` compiles it for all platforms, on a Mac with Docker.

## Contributing

We welcome contributions! If you'd like to contribute:
1. Fork the repository
2. Create a branch for your changes
3. Submit a pull request

## License

This project is licensed under the BSD 3-Clause License - see the [LICENSE](toolbox/LICENSE) file for details.