function links = buildLinks(net,ue,cfg)
%BUILDLINKS All potential BS links followed by the selected AP links.
assisted=find(ue.ap(:)>0);
links.ue=[(1:ue.n)';assisted];
links.tx=[ue.bs(:);net.nBS+ue.ap(assisted)];
links.isBS=[true(ue.n,1);false(numel(assisted),1)];
links.partner=zeros(numel(links.ue),1);
links.partner(assisted)=net.nBS+ue.ap(assisted);
links.partner(ue.n+(1:numel(assisted)))=ue.bs(assisted);
links.areaWeight=ue.areaWeight(links.ue);
links.n=numel(links.ue);
links.fraction=ones(links.n,numel(cfg));
w=reshape([cfg.omega],1,[]);
links.fraction(assisted,:)=repmat(w,numel(assisted),1);
links.fraction(ue.n+(1:numel(assisted)),:)=repmat(1-w,numel(assisted),1);
links.map=sparse(links.tx,(1:links.n)',1,numel(net.isBS),links.n);
links.toUE=sparse(links.ue,(1:links.n)',1,ue.n,links.n);
end
