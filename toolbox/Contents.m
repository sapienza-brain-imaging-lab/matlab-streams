% Streaming I/O Toolbox
% Version 0.1.0 22-Jul-2025
%
% This package contains a stream reader and a stream writer class, allowing 
% to read read binary data from files, GZ-compressed files, ZIP file entries, 
% and any Java input stream, and to write binary data to files and GZ-compressed 
% files, respectively. These utilities allow for example to read/write local 
% and remote GZ files (de)compressing them on the fly, without the need of 
% waiting for the entire contents to be read/written.
%
% The package also allows to read the list of entries in a ZIP file and 
% obtaining a stream reader for a specific entry, allowing to decompress 
% only specific entries in the file.