function results = run_all_scenarios()
%RUN_ALL_SCENARIOS Execute five desktop-simulation checks with assertions.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
run(fullfile(repoRoot, 'params', 'init_torque_map.m'));

cacheRoot = fullfile(tempdir, 'minivcu_public_cache');
if ~exist(cacheRoot, 'dir')
    mkdir(cacheRoot);
end
Simulink.fileGenControl('set', ...
    'CacheFolder', cacheRoot, ...
    'CodeGenFolder', cacheRoot);

modelName = 'VCU_TorqueControl';
modelFile = fullfile(repoRoot, 'model', [modelName '.slx']);
if ~exist(modelFile, 'file')
    build_public_model();
end
load_system(modelFile);

cases = struct( ...
    'Name', {'NominalLimit', 'RequestBelowLimit', 'LowSocLimit', ...
             'HighSpeedLimit', 'HighSocHighRequest'}, ...
    'VehSpd_kph', {20, 20, 20, 100, 20}, ...
    'Soc_pct', {70, 70, 10, 70, 100}, ...
    'TorqueReq_Nm', {100, 60, 100, 100, 120}, ...
    'ExpectedLimit_Nm', {85, 85, 30, 58, 105}, ...
    'ExpectedCmd_Nm', {85, 60, 30, 58, 105});

results = struct([]);
t = [0; 10];

for idx = 1:numel(cases)
    c = cases(idx);
    inputData = Simulink.SimulationData.Dataset;
    inputData = inputData.addElement( ...
        timeseries(repmat(c.VehSpd_kph, 2, 1), t), 'VehSpd');
    inputData = inputData.addElement( ...
        timeseries(repmat(c.Soc_pct, 2, 1), t), 'Soc');
    inputData = inputData.addElement( ...
        timeseries(repmat(c.TorqueReq_Nm, 2, 1), t), 'TorqueReq');

    simIn = Simulink.SimulationInput(modelName);
    simIn = simIn.setExternalInput(inputData);
    simIn = simIn.setVariable('bpVehSpd_kph', bpVehSpd_kph);
    simIn = simIn.setVariable('bpSoc_pct', bpSoc_pct);
    simIn = simIn.setVariable('tblTorqueLimit_Nm', tblTorqueLimit_Nm);
    simOut = sim(simIn);

    torqueCmdSeries = simOut.yout{1};
    torqueLimitSeries = simOut.yout{2};
    if ~isa(torqueCmdSeries, 'timeseries')
        torqueCmdSeries = torqueCmdSeries.Values;
    end
    if ~isa(torqueLimitSeries, 'timeseries')
        torqueLimitSeries = torqueLimitSeries.Values;
    end
    torqueCmd = torqueCmdSeries.Data(end);
    torqueLimit = torqueLimitSeries.Data(end);

    assert(abs(torqueCmd - c.ExpectedCmd_Nm) < 1e-9, ...
        '%s: unexpected TorqueCmd.', c.Name);
    assert(abs(torqueLimit - c.ExpectedLimit_Nm) < 1e-9, ...
        '%s: unexpected TorqueLimit.', c.Name);
    assert(torqueCmd <= torqueLimit + eps, ...
        '%s: torque command exceeds the limit.', c.Name);

    results(idx).Name = c.Name; %#ok<AGROW>
    results(idx).TorqueLimit_Nm = torqueLimit;
    results(idx).TorqueCmd_Nm = torqueCmd;
    results(idx).Passed = true;

    fprintf('PASS %-22s limit=%6.1f Nm command=%6.1f Nm\n', ...
        c.Name, torqueLimit, torqueCmd);
end

close_system(modelName, 0);
fprintf('All %d scenarios passed.\n', numel(cases));
end
