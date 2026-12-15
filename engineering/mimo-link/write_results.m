function write_results(out,folder)
%WRITE_RESULTS Store aggregate data and configuration, leaving reference files intact.
    if nargin < 2, folder = fullfile('results','local'); end
    if ~isfolder(folder), mkdir(folder); end
    save(fullfile(folder,'study.mat'),'out','-v7');
    fid = fopen(fullfile(folder,'ber.csv'),'w');
    if fid < 0, error('mimo:Write','Cannot write the results CSV.'); end
    closeFile = onCleanup(@() fclose(fid)); %#ok<NASGU>
    cfg = out.config;
    fprintf(fid,['channel,K_dB,csi,EsN0_dB,receiver,bits_per_use,net_bits_per_use,' ...
        'frames,bits,errors,ber,ber_frame_se,fer,channel_mse\n']);
    for c = 1:numel(cfg.channels)
        KdB = cfg.KdB;
        if strcmpi(cfg.channels{c},'Rayleigh'), KdB = -Inf; end
        write_plot_data(out,folder,c);
        for i = 1:numel(cfg.snrDb)
            for j = 1:numel(out.labels)
                fprintf(fid,'%s,%g,%s,%g,%s,%d,%.10g,%d,%d,%d,%.12g,%.12g,%.12g,%.12g\n', ...
                    cfg.channels{c},KdB,cfg.csi,cfg.snrDb(i),out.labels{j}, ...
                    out.bitsPerUse(j),out.netBitsPerUse(j),cfg.frames,out.totalBits(j), ...
                    out.bitErrors(i,j,c),out.ber(i,j,c),out.berSE(i,j,c), ...
                    out.fer(i,j,c),out.channelMSE(i,j,c));
            end
        end
    end
end

function write_plot_data(out,folder,c)
% Wide table for PGFPlots. The primary CSV always retains exact error counts.
    path = fullfile(folder,[lower(out.config.channels{c}) '.dat']);
    fid = fopen(path,'w');
    if fid < 0, error('mimo:Write','Cannot write plot data.'); end
    closeFile = onCleanup(@() fclose(fid)); %#ok<NASGU>
    fprintf(fid,'snr');
    for j = 1:numel(out.labels), fprintf(fid,' %s',out.labels{j}); end
    fprintf(fid,'\n');
    for i = 1:numel(out.config.snrDb)
        fprintf(fid,'%g',out.config.snrDb(i));
        values = out.ber(i,:,c);
        values(values == 0) = NaN;
        fprintf(fid,' %.12g',values);
        fprintf(fid,'\n');
    end
end
