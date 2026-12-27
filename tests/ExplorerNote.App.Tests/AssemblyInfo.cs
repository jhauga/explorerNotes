// The tests share nothing, so they run side by side.
[assembly: Parallelize(Scope = ExecutionScope.MethodLevel)]
