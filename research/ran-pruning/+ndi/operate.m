function out = operate(s,c,installed,allowSleep)
% OPERATE Start each period with the installed sites available.
% Choose sleep by load. Report service afterward, independently of selection.
assert(0<=c.sleep && c.sleep<c.wake && c.wake<1);
last = installed;
for t = 1:c.periods
    a = ndi.solve(s,c,installed,t);
    if allowSleep
        while nnz(a.active)>1
            changed = false;
            [~,order] = sort(a.rho);
            for i = order(:).'
                if ~a.active(i) || a.rho(i)>=c.sleep, continue; end
                proposed = a.active;
                proposed(i) = false;
                b = ndi.solve(s,c,proposed,t);
                if max(b.offered)<c.wake
                    a = b;
                    changed = true;
                    break;  % rerank with the new interference and association
                end
            end
            if ~changed, break; end
        end
    end
    out.period(t) = a;
    out.active(:,t) = a.active;
    out.wakes(t) = nnz(a.active & ~last);
    last = a.active;
    % Retired sites consume zero. Only installed, inactive sites sleep.
    watts = nnz(a.active)*c.activeW + c.slopeW*sum(a.rho) ...
        + nnz(installed & ~a.active)*c.sleepW;
    out.kWh(t) = (c.periodHours*watts+out.wakes(t)*c.wakeWh)/1000;
end
out.installed = installed;
end
