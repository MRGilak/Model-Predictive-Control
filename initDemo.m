function initDemo()
    % initDemo - Single-line initialization for demo scripts
    %   The function automatically:
    %   - Adds src to MATLAB path
    %   - Adds the controllers package
    %   - Adds the appropriate demos folder (auto-detected)
    
    % Get src root
    src_root = fileparts(mfilename('fullpath'));
    
    % Add src to path first
    addpath(src_root, '-begin');
    
    % Auto-detect controller type from calling script location
    stack = dbstack('-completenames');
    controller_type = '';
    
    for i = 2:numel(stack)
        if contains(stack(i).file, [filesep 'scripts' filesep 'dmc' filesep])
            controller_type = 'dmc';
            break;
        elseif contains(stack(i).file, [filesep 'scripts' filesep 'epfc' filesep])
            controller_type = 'epfc';
            break;
        end
    end
    
    % Run bootstrap to handle additional setup
    run(fullfile(src_root, 'bootstrap.m'));
    
    % Put the appropriate demos folder first, since both folders contain
    % functions with the same names
    if ~isempty(controller_type)
        demos_path = fullfile(src_root, 'utils', controller_type);
        if exist(demos_path, 'dir')
            addpath(demos_path, '-begin');
        end
    end
end
