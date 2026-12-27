// Each test works in a scratch folder of its own, so tests can run side by side.
[assembly: Parallelize(Scope = ExecutionScope.MethodLevel)]
