function printBestEE(label,value,mm,k,epsilon_vec,M_V_vec,M_H_vec,M_tot_vec)
%PRINTBESTEE Print the best finite energy efficiency and its grid location.
fprintf('\n%s\n',label);
if isfinite(value)
    fprintf('  M = %d x %d (%d antennas), epsilon = %.4f, EE = %.6f Mbit/J\n', ...
        M_V_vec(mm),M_H_vec(mm),M_tot_vec(mm),epsilon_vec(k),value);
else
    fprintf('  No finite EE samples in this grid.\n');
end
end
