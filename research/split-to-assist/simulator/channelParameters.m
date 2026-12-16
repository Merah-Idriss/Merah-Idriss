function c = channelParameters(p,type)
%CHANNELPARAMETERS Common channel defaults plus nonempty type overrides.
c=p.channel;
if islogical(type) || isnumeric(type)
    if type, type='bs'; else, type='ap'; end
else
    type=lower(char(type));
end
assert(ismember(type,{'bs','ap'}),'Channel type must be BS or AP.');
if isfield(p.(type),'channel')
    overrides=p.(type).channel;
    names=fieldnames(overrides);
    for j=1:numel(names)
        if ~isempty(overrides.(names{j}))
            c.(names{j})=overrides.(names{j});
        end
    end
end
end
