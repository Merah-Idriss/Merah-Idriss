function export_constellations(folder)
%EXPORT_CONSTELLATIONS Export one actual frame for the TikZ scatter plots.
%   From the root folder, run addpath('figures') and export_constellations().
    if nargin < 1, folder = fullfile('results','local'); end
    if ~isfolder(folder), mkdir(folder); end
    frame = inspect_frame(false);
    v = [frame.samples(:,1) frame.zf(:,1) frame.mmse(:,1)];
    fid = fopen(fullfile(folder,'constellations.dat'),'w');
    if fid < 0, error('mimo:Write','Cannot write constellation samples.'); end
    closeFile = onCleanup(@() fclose(fid)); %#ok<NASGU>
    fprintf(fid,'rxI zfI mmseI rxQ zfQ mmseQ\n');
    fprintf(fid,'%.9g %.9g %.9g %.9g %.9g %.9g\n',[real(v) imag(v)].');
end
