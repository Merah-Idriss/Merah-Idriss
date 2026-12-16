function [UE_locs_all, VoronoiInner, BS_locs, BS_all, ...
    VoronoiExpanded, idx_inner, AreaUnion] = bsapNetworkGen( ...
    lambda_BS,lambda_UE,area_side,N_real,h_UT,h_BS,ISD,varargin)
%BSAPNETWORKGEN Generate and clip cells with the portable geometry routines.
% The ICC layout samples a Poisson target count, then enforces a minimum
% site separation and an inset from the outer square. Rectangular cells
% are clipped with half-planes. Choose ppp for an unconstrained process.

parser=inputParser;
addParameter(parser,'Backend','icc2026_portable');
addParameter(parser,'GuardFactor',2,@(x)isnumeric(x)&&isscalar(x)&&x>=1);
addParameter(parser,'Verbose',false,@(x)isscalar(x));
addParameter(parser,'RngSeed',[],@(x)isempty(x)||(isnumeric(x)&&isscalar(x)));
addParameter(parser,'SampleUEOnPadded',true,@(x)isscalar(x));
addParameter(parser,'ReturnOnlyUEInsideUnion',true,@(x)isscalar(x));
addParameter(parser,'MinISDFactor',.6,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>=0);
addParameter(parser,'EdgeGapFactor',.7,@(x)isnumeric(x)&&isscalar(x)&&isfinite(x)&&x>=0);
parse(parser,varargin{:}); o=parser.Results;
backend=lower(char(o.Backend));
assert(any(strcmp(backend,{'icc2026','icc2026_portable','ppp'})), ...
    'BSAP:GeometryBackend','geometry.backend must be icc2026, icc2026_portable, or ppp.');
previous=rng; restore=onCleanup(@()rng(previous)); %#ok<NASGU>
requested=backend;
if strcmp(backend,'icc2026')
    backend='icc2026_portable';
end
options={'GuardFactor',o.GuardFactor,'RngSeed',o.RngSeed, ...
    'Verbose',logical(o.Verbose),'SampleUEOnPadded',logical(o.SampleUEOnPadded), ...
    'ReturnOnlyUEInsideUnion',logical(o.ReturnOnlyUEInsideUnion)};
if strcmp(backend,'ppp')
    [UE_locs_all,VoronoiInner,BS_locs,BS_all,VoronoiExpanded,idx_inner,AreaUnion]= ...
        bsapPPPNetworkGen(lambda_BS,lambda_UE,area_side,N_real,h_UT,h_BS,ISD, ...
        options{:},'MinISDFactor',0,'EdgeGapFactor',0);
else
    [UE_locs_all,VoronoiInner,BS_locs,BS_all,VoronoiExpanded,idx_inner,AreaUnion]= ...
        portableICC(lambda_BS,lambda_UE,area_side,N_real,h_UT,h_BS,ISD,o);
end
description='Poisson target count; greedy hard-core placement; padded edge inset';
if strcmp(backend,'ppp'), description='unrestricted homogeneous planar PPP'; end
VoronoiInner.BackendRequested=requested;
VoronoiInner.BackendUsed=backend;
VoronoiInner.PlacementDescription=description;
VoronoiExpanded.BackendRequested=requested;
VoronoiExpanded.BackendUsed=backend;
VoronoiExpanded.PlacementDescription=description;
if ~strcmp(backend,'ppp')
    VoronoiInner.ICC2026SourceSHA256= ...
        '5d7d59bc00fbca832d4a3097d6debbf7c9a7cf1fc058036b712bcba7d9717252';
    VoronoiExpanded.ICC2026SourceSHA256=VoronoiInner.ICC2026SourceSHA256;
    VoronoiInner.MinISDFactor=o.MinISDFactor;
    VoronoiInner.EdgeGapFactor=o.EdgeGapFactor;
end
end

function [U,Vin,B,Ball,Vexp,inner,A]=portableICC(lb,lu,L,N,hUT,hBS,ISD,o)
% Same ordered scalar placement draws/rejections as the supplied generator.
if ~isempty(o.RngSeed), rng(o.RngSeed); end
padded=o.GuardFactor*L;
minimum=o.MinISDFactor*ISD; gap=o.EdgeGapFactor*minimum;
lo=-padded/2+gap; hi=padded/2-gap;
if lo>=hi
    error('BSAP:ICC2026Inset','ICC2026 edge margin %.2f is too large for padded side %.2f.',gap,padded);
end
target=originalPoisson(lb*padded^2);
xy=zeros(0,2); tries=0; maxTries=max(1000,30*max(1,target));
while size(xy,1)<target && tries<maxTries
    tries=tries+1;
    x=lo+(hi-lo)*rand; y=lo+(hi-lo)*rand;
    if isempty(xy)
        ok=true;
    else
        dx=xy(:,1)-x; dy=xy(:,2)-y;
        ok=all(dx.^2+dy.^2>=minimum^2);
    end
    if ok, xy(end+1,:)=[x y]; end %#ok<AGROW>
end
if isempty(xy), error('BSAP:ICC2026NoBS','No BS placed; check GuardFactor/ISD/area.'); end
if size(xy,1)<target && o.Verbose
    warning('BSAP:ICC2026Placement','Placed %d/%d BSs on padded inset.',size(xy,1),target);
end
% VoronoiLimit begins with unique([x,y],'rows'), which sorts generators.
xy=unique(xy,'rows');
inner=abs(xy(:,1))<=L/2 & abs(xy(:,2))<=L/2;
bounds=[-L/2 L/2 -L/2 L/2];
[polygons,areas]=bsapVoronoiCells(xy,o.GuardFactor*bounds);
Vexp=packVoronoi(xy,polygons,areas,o.GuardFactor*bounds);
[polygons,areas]=bsapVoronoiCells(xy,bounds,find(inner));
Vin=packVoronoi(xy(inner,:),polygons,areas,bounds);
A=sum(areas); Vin.UnionArea=A; Vin.GlobalIndices=find(inner);
Vin.UnionPolygons=polygons;
Ball=[xy.';hBS*ones(1,size(xy,1))]; B=Ball(:,inner);
U=zeros(3,0,N);
if N==0, return; end
sampleSide=L;
if o.SampleUEOnPadded && o.ReturnOnlyUEInsideUnion, sampleSide=padded; end
% Original UE generator uses a volumetric mean and random UE height. The
% simulation's separate generateUEs deliberately retains its planar model.
counts=originalPoisson(lu*sampleSide^2*hUT*ones(1,N));
points=cell(1,N); maximum=0;
for r=1:N
    n=counts(r);
    points{r}=[sampleSide*(rand(1,n)-.5);sampleSide*(rand(1,n)-.5);hUT*rand(1,n)];
    if o.ReturnOnlyUEInsideUnion && n>0
        q=points{r}(1:2,:).'; owner=bsapNearestOwner(xy,q);
        keep=all(abs(q)<=L/2,2)&inner(owner);
        points{r}=points{r}(:,keep);
    end
    maximum=max(maximum,size(points{r},2));
end
U=nan(3,maximum,N);
for r=1:N, U(:,1:size(points{r},2),r)=points{r}; end
end

function n=originalPoisson(mu)
if exist('poissrnd','file')||exist('poissrnd','builtin')
    n=poissrnd(mu);
else
    % Exact Poisson law; the random stream differs from MATLAB poissrnd.
    n=bsapPoisson(mu);
end
end

function v=packVoronoi(xy,polygons,areas,bounds)
V=zeros(0,2); C=cell(numel(polygons),1); offset=0;
for k=1:numel(polygons)
    count=size(polygons{k},1); C{k}=offset+(1:count);
    V=[V;polygons{k}]; offset=offset+count; %#ok<AGROW>
end
v=struct('V',V,'C',{C},'XY',xy,'Polygons',{polygons}, ...
    'Area',areas(:),'Bounds',bounds);
end
