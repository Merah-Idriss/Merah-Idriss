function a = conditionalActivity(kind,r,q,upperMode,requestRatio)
%CONDITIONALACTIVITY Activity of another positive-fraction co-server.
% r and q are the serving/interfering loads; scalar and matrix inputs expand.
% 'upper' selects one of the configured activity formulas.
% Workload and quiet-input bounds need link/traffic context from the PHY
% solver and cannot be evaluated from r,q alone.
% Markov: min(1,q/r,q*(1+r+q)/(r+q+r*q)), valid for BUSY conditioning
% in the independent exponential-completion-clock approximation. It is not
% a universal upper bound for shared-parent-size PS queues.
% 'markov_envelope': q/(r+q-r*q), an envelope in a two-state Markov
% busy/idle surrogate, not a guaranteed bound for the coupled PS queues.
% 'markov_rates': the tighter ON/OFF envelope at the known total request
% ratio requestRatio=lambda_interferer/lambda_server. This fifth argument
% counts positive-fraction requests, not their traffic volumes or busy starts.
% The load-dependent expression rigorously bounds P(interferer busy | server busy). Applying it
% to P(interferer busy | server serves a particular spatial class) is an
% additional busy-conditioning closure, not a pointwise queueing theorem.
% At r=0 the conditioning event is undefined; use the conservative value one.
% Legacy 'one' always means the constant-one worst case.
if nargin<4 || isempty(upperMode), upperMode='load_dependent'; end
if any(~isfinite(r(:))) || any(~isfinite(q(:)))
    error('BSAP:Activity','Activity loads must be finite.');
end
r=min(1,max(0,double(r))); q=min(1,max(0,double(q)));
r=r+zeros(size(q)); q=q+zeros(size(r));
switch kind
    case 'one', a=ones(size(q));
    case 'upper'
        switch upperMode
            case 'one', a=ones(size(q));
            case 'load_dependent'
                a=ones(size(q)); use=r>0;
                a(use)=min(1,q(use)./r(use));
            case 'workload'
                error('BSAP:WorkloadActivityContext',...
                    ['The workload upper requires link capacities, fractions, ' ...
                    'and shared-traffic workload context. Evaluate it through ' ...
                    'FixedPointIterations/evaluatePHY, not from r and q alone.']);
            case 'quiet_input'
                error('BSAP:QuietInputActivityContext',...
                    ['The quiet-input upper requires link capacities, fractions, ' ...
                    'and partner request intensities. Evaluate it through ' ...
                    'FixedPointIterations/evaluatePHY, not from r and q alone.']);
            case 'markov_envelope'
                den=r+q-r.*q;
                a=ones(size(den)); use=den>0;
                a(use)=q(use)./den(use);
            case 'markov_rates'
                if nargin<5 || isempty(requestRatio)
                    error('BSAP:MarkovRatesActivityContext',...
                        ['The request-rate Markov upper requires ' ...
                        'lambda_interferer/lambda_server as a fifth argument.']);
                end
                if ~isnumeric(requestRatio) || ~isreal(requestRatio) || ...
                        any(isnan(requestRatio(:))) || any(requestRatio(:)<0)
                    error('BSAP:Activity',...
                        'Request-rate ratios must be real and nonnegative (Inf is allowed).');
                end
                t=double(requestRatio);
                r=r+zeros(size(t)); q=q+zeros(size(t));
                t=t+zeros(size(r));
                a=ones(size(r));
                a(r>0 & q==0)=0;
                use=r>0 & q>0 & t<=1;
                a(use)=q(use).*((q(use)+t(use).*(1-q(use)))./...
                    (q(use)+r(use).*t(use).*(1-q(use))));
                use=r>0 & q>0 & t>1;
                % Divide the t>=1 expression by t to avoid Inf/Inf when
                % the serving request rate vanishes or the ratio is large.
                u=1./t(use);
                a(use)=q(use).*((r(use)+(1-r(use)).*u)./...
                    (r(use)+q(use).*(1-r(use)).*u));
            case 'markov'
                a=ones(size(q)); use=r>0;
                ratio=q(use)./r(use);
                markov=q(use).*(1+r(use)+q(use))./...
                    (r(use)+q(use)+r(use).*q(use));
                a(use)=min(1,min(ratio,markov));
            otherwise
                error('BSAP:Activity','Unknown upper activity mode %s.',upperMode);
        end
    case 'zero', a=zeros(size(q));
    case 'marginal', a=q;
    case 'lower'
        den=q.*(1-r)+2*r;
        a=zeros(size(den));
        use=den>0;
        a(use)=q(use).^2.*(1-r(use))./den(use);
    otherwise, error('BSAP:Activity','Unknown activity choice %s.',kind);
end
a=min(1,max(0,a));
end
