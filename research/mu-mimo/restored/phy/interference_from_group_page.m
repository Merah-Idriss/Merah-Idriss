function I = interference_from_group_page(Hcross,Wint,P_Tx)
% One column of Hcross per victim. Power is shared by the actual beams.
if isempty(Wint)
    I = zeros(size(Hcross,2),1);
    return;
end
I = real(sum((P_Tx/size(Wint,2))*abs(Hcross'*Wint).^2,2));
end
