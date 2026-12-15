function test_load()
%TEST_LOAD Closed forms for isolated, heterogeneous and overloaded queues.
    isolated = solve_load([1;1],[.1;.2],1,1,1,1);
    assert(isolated.stable && abs(isolated.edge-.7)<1e-9 && isolated.coverage==1);
    two = solve_load([1;3],[.2;.4],1,1,1,1);
    assert(abs(two.offered-.4)<1e-9 && abs(two.edge-.6)<1e-9);
    saturated = solve_load(1,2,1,1,1,1);
    assert(~saturated.stable && saturated.edge==0 && saturated.offered==2);
    report = ran_demo(false);
    assert(height(report)==9 && report.feasible(1));
end
