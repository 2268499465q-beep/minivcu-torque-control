function modelFile = build_public_model()
%BUILD_PUBLIC_MODEL Rebuild the public MiniVCU torque-control model.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
modelDir = fullfile(repoRoot, 'model');
modelName = 'VCU_TorqueControl';
modelFile = fullfile(modelDir, [modelName '.slx']);

if ~exist(modelDir, 'dir')
    mkdir(modelDir);
end

if bdIsLoaded(modelName)
    close_system(modelName, 0);
end

if exist(modelFile, 'file')
    delete(modelFile);
end

new_system(modelName);
set_param(modelName, ...
    'SolverType', 'Fixed-step', ...
    'Solver', 'FixedStepDiscrete', ...
    'FixedStep', '0.1', ...
    'StopTime', '10', ...
    'SaveOutput', 'on', ...
    'OutputSaveName', 'yout', ...
    'SaveFormat', 'Dataset');

add_block('simulink/Sources/In1', [modelName '/VehSpd'], ...
    'Position', [45 55 75 75]);
add_block('simulink/Sources/In1', [modelName '/Soc'], ...
    'Position', [45 125 75 145]);
add_block('simulink/Sources/In1', [modelName '/TorqueReq'], ...
    'Position', [45 210 75 230]);

lookupPath = [modelName '/TorqueLimitMap'];
add_block('simulink/Lookup Tables/2-D Lookup Table', lookupPath, ...
    'Position', [165 65 280 145], ...
    'BreakpointsForDimension1', 'bpVehSpd_kph', ...
    'BreakpointsForDimension2', 'bpSoc_pct', ...
    'Table', 'tblTorqueLimit_Nm', ...
    'ExtrapMethod', 'Clip');

minPath = [modelName '/TorqueLimiter'];
add_block('simulink/Math Operations/MinMax', minPath, ...
    'Position', [355 135 405 190], ...
    'Function', 'min', ...
    'Inputs', '2');

add_block('simulink/Sinks/Out1', [modelName '/TorqueCmd'], ...
    'Position', [500 145 530 165]);
add_block('simulink/Sinks/Out1', [modelName '/TorqueLimit'], ...
    'Position', [500 80 530 100]);

add_line(modelName, 'VehSpd/1', 'TorqueLimitMap/1', 'autorouting', 'on');
add_line(modelName, 'Soc/1', 'TorqueLimitMap/2', 'autorouting', 'on');
add_line(modelName, 'TorqueReq/1', 'TorqueLimiter/1', 'autorouting', 'on');
add_line(modelName, 'TorqueLimitMap/1', 'TorqueLimiter/2', 'autorouting', 'on');
add_line(modelName, 'TorqueLimitMap/1', 'TorqueLimit/1', 'autorouting', 'on');
add_line(modelName, 'TorqueLimiter/1', 'TorqueCmd/1', 'autorouting', 'on');

set_param(modelName, 'Location', [100 100 860 520]);
save_system(modelName, modelFile);
close_system(modelName, 0);

fprintf('Built public model: %s\n', modelFile);
end
