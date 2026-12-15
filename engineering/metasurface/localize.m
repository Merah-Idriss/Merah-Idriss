function out = localize(showPlot)
%LOCALIZE Recover an on-grid direction from a frequency-coded aperture.
%   The dictionary is an analytical surrogate for a calibrated field sweep.
%   Each resonator contributes a different complex frequency response.
    if nargin<1, showPlot=true; end
    old=rng; restore=onCleanup(@() rng(old)); %#ok<NASGU>
    rng(14,'twister');
    f=linspace(5e9,6e9,161)';
    angle=-65:65;
    c=299792458;
    [ix,iy]=meshgrid(-1.5:1:1.5);
    x=ix(:)*c/(2*mean(f));
    % A single cut through the array. Unique resonances break mirror symmetry.
    f0=5e9+rand(1,numel(iy))*1e9;
    response=1./(1+2i*45*(f./f0-1));
    A=zeros(numel(f),numel(angle));
    for k=1:numel(f)
        steering=exp(2i*pi*f(k)/c*x*sind(angle));
        A(k,:)=response(k,:)*steering;
    end
    A=A./sqrt(sum(abs(A).^2,1));
    target=23;
    clean=exp(.7i)*A(:,angle==target);
    [~,idx]=max(abs(A'*clean));
    assert(angle(idx)==target,'Noise-free matched filter must recover the source.');
    snrDb=12;
    noise=(randn(size(f))+1i*randn(size(f)))/sqrt(2*numel(f)*10^(snrDb/10));
    y=clean+noise;
    score=abs(A'*y)/norm(y);
    [~,idx]=max(score);
    out=struct('grid',angle,'correlation',score,'estimate',angle(idx),'target',target);
    if showPlot
        figure('Color','w'); plot(angle,score,'LineWidth',2); hold on;
        plot(angle(idx),score(idx),'o','MarkerSize',9);
        xlabel('Angle (degrees)'); ylabel('Normalized correlation'); grid on;
    end
end
