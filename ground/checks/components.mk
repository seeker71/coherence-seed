define verify_projection
@set -eu; $(SAID) \
  work=$(scratch_dir); export DENO_DIR="$$work/deno"; \
  trap 'rm -rf "$$work"' EXIT; \
  ./ck text ground/search-trace.ck > "$$work/reference"; \
  module() { printf '%s\n' ground/search-package.ck "nums/lang-$$1.ck" | ./ck text nums/write-text.ck > "$$2"; }; \
  adapter() { printf %s "$$1" | ./ck text ground/search-targets.ck; }; \
  compare() { test "$$(cat "$$work/actual")" = "$$(cat "$$work/reference")" || { diff -u "$$work/reference" "$$work/actual"; return 1; }; }; \
  module bml "$$work/search.bml"; ./ck text ground/search-reenter.ck < "$$work/search.bml" > "$$work/actual"; compare; echo "projection: BML matched five callback traces and the named-field case"; \
  if command -v python3 >/dev/null 2>&1; then \
  module python "$$work/search.py"; printf operators.py | ./ck text nums/runtime-text.ck > "$$work/form.py"; adapter python-runtime >> "$$work/form.py"; adapter python-reader >> "$$work/search.py"; \
  python3 "$$work/search.py" > "$$work/actual"; compare; echo "projection: Python matched five callback traces and the named-field case"; \
  fi; \
  if command -v deno >/dev/null 2>&1; then \
  module typescript "$$work/search.ts"; ./ck text nums/runtime-typescript.ck > "$$work/form.ts"; adapter typescript-reader >> "$$work/search.ts"; \
  deno run "$$work/search.ts" > "$$work/actual"; compare; echo "projection: TypeScript matched five callback traces and the named-field case"; \
  fi; \
  jhome=$${JAVA_HOME:-}; javac=$${jhome:+$$jhome/bin/}javac; java=$${jhome:+$$jhome/bin/}java; \
  if "$$javac" -version >/dev/null 2>&1; then \
  mkdir -p "$$work/j/form/write" "$$work/j/form/machine"; module java "$$work/j/form/write/Writer.java"; adapter java-lists > "$$work/j/form/write/Lists.java"; \
  for type in Node Entry Blueprinted Fault Recipe Runtime; do printf '%s' "$$type" | ./ck text nums/runtime-text.ck > "$$work/j/form/$$type.java"; done; \
  printf '%s\n' nums/instructions.ck nums/lang-java.ck | ./ck text nums/write-text.ck > "$$work/j/form/machine/Instructions.java"; \
  adapter java-reader > "$$work/j/Check.java"; "$$javac" "$$work/j"/form/*.java "$$work/j"/form/write/*.java "$$work/j/form/machine/Instructions.java" "$$work/j/Check.java"; \
  "$$java" -cp "$$work/j" Check > "$$work/actual"; compare; echo "projection: the Java view selected and joined callback traces through BMF iteration and matched the Form answers"; \
  fi; \
  if command -v dotnet >/dev/null 2>&1 && version=$$(dotnet --version 2>/dev/null); then \
  mkdir "$$work/cs"; module csharp "$$work/cs/Writer.cs"; printf Form.cs | ./ck text nums/runtime-text.ck > "$$work/cs/Form.cs"; adapter csharp-reader > "$$work/cs/Program.cs"; \
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net%s.0</TargetFramework></PropertyGroup></Project>\n' "$${version%%.*}" > "$$work/cs/Fixture.csproj"; \
  dotnet build "$$work/cs/Fixture.csproj" -nodeReuse:false -p:UseSharedCompilation=false -o "$$work/net" --nologo --verbosity quiet; \
  dotnet "$$work/net/Fixture.dll" > "$$work/actual"; compare; echo "projection: C# matched five callback traces and the named-field case"; \
  fi;
endef
