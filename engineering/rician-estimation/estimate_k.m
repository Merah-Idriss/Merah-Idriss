function out = estimate_k(showPlot)
%ESTIMATE_K Compare Rician K estimates with known and fitted diffuse power.
%   All estimators operate on the same complex samples for a fair comparison.
    if nargin<1, showPlot=true; end
    old=rng; restore=onCleanup(@() rng(old)); %#ok<NASGU>
    rng(32,'twister');
    n=30; trials=10000;
    db=-25:5:25;
    results=zeros(numel(db),3);
    for k=1:numel(db)
        K=10^(db(k)/10);
        % Complex diffuse variance is one, with 1/2 per real component.
        noise=(randn(n,trials)+1i*randn(n,trials))/sqrt(2);
        h=sqrt(K)*exp(1i*pi/3)+noise;
        coherent=abs(mean(h,1)).^2;
        diffuse=var(h,0,1);
        % Nuisance variance is independent of the complex Gaussian mean.
        % The finite-sample correction can be negative near K = 0.
        corrected=(n-2)/(n-1)*coherent./diffuse-1/n;
        results(k,:)=[mean(coherent),mean(corrected),mean(corrected<0)];
    end
    out=struct('trueK',10.^(db(:)/10),'known',results(:,1), ...
        'corrected',results(:,2),'negativeFraction',results(:,3));
    if showPlot
        figure('Color','w');
        semilogx(out.trueK,results(:,1:2)-out.trueK,'LineWidth',1.6); hold on;
        semilogx(out.trueK,ones(size(db))/n,'k--');
        xlabel('True K (linear)'); ylabel('Estimated bias (linear)');
        legend('Known variance','Corrected','1/N'); grid on;
    end
end
