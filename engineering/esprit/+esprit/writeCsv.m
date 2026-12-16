function writeCsv(out, filename)
%WRITECSV Export one row per SNR and source to a chosen CSV file.
%   esprit.writeCsv(out, 'my_study.csv') overwrites that file if it exists.

    [fid, message] = fopen(filename, 'w');
    if fid == -1
        error('esprit:FileOpen', 'Cannot open the CSV file. %s', message);
    end
    closeFile = onCleanup(@() fclose(fid)); %#ok<NASGU>
    fprintf(fid, ['snr_db,angle_deg,trials,tolerance_deg,rmse_deg,' ...
                  'success_probability,joint_success_probability,projection_rate\n']);

    cfg = out.cfg;
    for k = 1:numel(cfg.snrDb)
        for j = 1:numel(cfg.anglesDeg)
            fprintf(fid, '%.12g,%.12g,%d,%.12g,%.12g,%.12g,%.12g,%.12g\n', ...
                cfg.snrDb(k), cfg.anglesDeg(j), cfg.numTrials, cfg.toleranceDeg, ...
                out.rmseDeg(k,j), out.successProbability(k,j), ...
                out.jointSuccessProbability(k), out.projectionRate(k,j));
        end
    end
    [~, errorNumber] = ferror(fid);
    if errorNumber ~= 0
        error('esprit:FileWrite', 'Could not finish writing results to disk.');
    end
end
