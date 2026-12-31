using Test, LSODA, SciMLBase

@testset "LSODA initial step" begin
    unitrhs!(du, u, p, t) = (du[1] = 1.0; nothing)
    exponential!(du, u, p, t) = (du[1] = u[1]; nothing)
    prob = ODEProblem(unitrhs!, [0.0], (0.0, 1.0))
    @testset "User initial step and native bounds" begin
        automatic = solve(prob, lsoda())
        @test automatic.retcode == ReturnCode.Success
        @test automatic.t[end] == 1.0
        @test automatic.u[end][1] ≈ 1.0
        @test solve(prob, lsoda(); dt = 0.0).t == automatic.t
        @test solve(prob, lsoda(); dt = nothing).t == automatic.t
        for dt in (0.125, 0.25)
            sol = solve(prob, lsoda(); dt)
            @test sol.retcode == ReturnCode.Success
            @test sol.t[2] == dt
            @test sol.t[end] == 1.0
            @test sol.u[end][1] ≈ 1.0
        end
        capped = solve(prob, lsoda(); dt = 0.5, dtmax = 0.125)
        @test capped.t[2] == 0.125
        @test maximum(diff(capped.t)) <= 0.125 + eps()
        stopped = solve(prob, lsoda(); dt = 0.5, tstops = [0.125])
        @test stopped.t[2] == 0.125
        @test stopped.t[end] == 1.0
        saved = solve(prob, lsoda(); dt = 0.125, saveat = [0.03125, 0.0625, 0.5])
        @test saved.t == [0.03125, 0.0625, 0.5, 1.0]
        @test first.(saved.u) ≈ saved.t
        @test solve(remake(prob; dt = 0.25), lsoda()).t[2] == 0.25
    end
    @testset "Native failure propagation controls" begin
        hard = ODEProblem(exponential!, [1.0], (0.0, 1.0))
        sol = solve(hard, lsoda(); dt = 0.125, dtmin = 0.125, abstol = 1.0e-12, reltol = 1.0e-12)
        @test sol.retcode == ReturnCode.ConvergenceFailure
        @test last(sol.t) < 1.0
        limited = solve(prob, lsoda(); maxiters = 1, save_everystep = false)
        @test limited.retcode == ReturnCode.MaxIters
        @test last(limited.t) < 1.0
    end

    # A rejected options structure must never reach the native stepping routine.
    @test solve(prob, lsoda(); dtmax = -1.0).retcode == ReturnCode.InitialFailure
end
