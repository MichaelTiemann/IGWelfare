function [code_num, prefix_ch, slot_num, code_tag] = Parse_Commitment_Code(id_in)
%% SINGLE SOURCE OF TRUTH FOR PREFIXED COMMITMENT & WEDGE CODE PARSING
% File: src/data/Parse_Commitment_Code.m
% Maps prefixed commitment IDs onto disjoint positive integer namespaces:
%   C01..C90 ->   1..90   (2023-26 Coalition & Constructive SS1/SS2 C71..C78)
%   W1..W4   ->  91..94   (Topkis Supermodular Wedges)
%   K01..K99 -> 101..199  (John Key 2008-2016 Portfolio Commitments)
%   E01..E99 -> 201..299  (Sir Bill English 2008-2017 Fiscal/IDI/Spatial Architecture)
%   A01..A99 -> 301..399  (Jacinda Ardern 2017-2023 Commitments)
%   I01..I99 -> 401..499  (IGWelfare Atomic Decomposition & Residual Closure)

s = strtrim(char(id_in));
code_num  = 0;
prefix_ch = '';
slot_num  = 0;
code_tag  = '';
if isempty(s)
    return;
end

tok_w = regexp(s, '^[wW]0*([1-4])(?:_|$)', 'tokens', 'once');
if ~isempty(tok_w)
    w_idx     = round(str2double(tok_w{1}));
    prefix_ch = 'W';
    slot_num  = w_idx;
    code_num  = (100 - 10) + w_idx;
    code_tag  = sprintf('W%d', w_idx);
    return;
end

tok = regexp(s, '^([cCkKeEaAiI])0*(\d+)(?:_|$)', 'tokens', 'once');
if isempty(tok)
    return;
end

prefix_ch = upper(tok{1});
slot_num  = round(str2double(tok{2}));
pfx_order = 'CKEAI';
pfx_idx   = find(pfx_order == prefix_ch, 1) - 1;
if isempty(pfx_idx) || slot_num < 1 || slot_num >= 100
    code_num = 0;
    return;
end
if prefix_ch == 'C' && slot_num > (100 - 10)
    code_num = 0;
    return;
end

code_num = 100 * pfx_idx + slot_num;
if slot_num < 10
    code_tag = sprintf('%s0%d', prefix_ch, slot_num);
else
    code_tag = sprintf('%s%d', prefix_ch, slot_num);
end
end
