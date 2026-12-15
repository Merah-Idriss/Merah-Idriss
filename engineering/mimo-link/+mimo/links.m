function links = links()
%LINKS First four configurations carry four information bits per slot.
    links = [make('siso',1,1,4,{'SISO'}), ...
             make('alamouti',2,1,4,{'Alamouti21'}), ...
             make('alamouti',2,2,4,{'Alamouti22'}), ...
             make('sm',2,2,2,{'ZF4','MMSE4'}), ...
             make('sm',2,2,4,{'ZF8','MMSE8'})];
end

function item = make(mode,nt,nr,b,labels)
    item.mode = mode;
    item.nt = nt;
    item.nr = nr;
    item.b = b;
    item.bitsPerUse = b * (1 + strcmp(mode,'sm'));
    item.labels = labels;
end
