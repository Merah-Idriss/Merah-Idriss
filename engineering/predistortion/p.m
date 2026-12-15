function param = p(order, memory_depth, nIterations, learning_rate)
%P Initialize the memory polynomial used by the indirect learning loop.
%   param = p(7, 3, 200, 0.99) creates a 21-coefficient identity filter.
%   Depth includes the present sample. Columns are grouped by order,
%   then by increasing delay, as in basis_function.

    positiveInteger = {'scalar', 'real', 'finite', 'integer', 'positive'};
    validateattributes(order, {'numeric'}, positiveInteger, 'p', 'order');
    validateattributes(memory_depth, {'numeric'}, positiveInteger, 'p', 'memory_depth');
    validateattributes(nIterations, {'numeric'}, positiveInteger, 'p', 'nIterations');
    validateattributes(learning_rate, {'numeric'}, ...
        {'scalar', 'real', 'finite', '>', 0, '<=', 1}, 'p', 'learning_rate');

    param.order = double(order);
    param.memory_depth = double(memory_depth);
    param.nIterations = double(nIterations);
    param.learning_rate = double(learning_rate);
    param.number_basis_function = param.order * param.memory_depth;
    param.coeff = zeros(param.number_basis_function, 1);
    param.coeff(1) = 1;    % Unit gain, order 1, delay 0
end
