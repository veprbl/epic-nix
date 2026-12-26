{ lib
, stdenv
, fetchFromGitHub
, acts-src
, boost
, cmake
, dd4hep
, fmt
, hepmc3
, eigen
, nlohmann_json
, python3
, root
, onetbb
}:

stdenv.mkDerivation (self: with self; {
  pname = "acts";
  version = "49.1.0.${acts-src.shortRev or "dirty"}";

  src = acts-src;

  patches = [
    ./geant4-interface-cxx-standard.patch
  ];

  postPatch = ''
    if [ -f cmake/ActsCodegen.cmake ]; then
      substituteInPlace cmake/ActsCodegen.cmake \
        --replace-warn 'if(uv_exe STREQUAL "uv_exe-NOTFOUND")' 'if(FALSE)' \
        --replace-warn '${"$"}{ARGS_PYTHON_VERSION}' '${python3.interpreter}' \
        --replace-warn 'env -i ''${uv_exe} run --quiet --python' "" \
        --replace-warn 'env -i UV_NO_CACHE=1 ''${uv_exe} run --quiet --python' "" \
        --replace-warn '--no-project ''${_arg_isolated} ''${_with_args}' ""
      export PYTHONPATH="$PWD/codegen/src:$PYTHONPATH"
    fi
    sed -i Plugins/DD4hep/include/ActsPlugins/DD4hep/DD4hepFieldAdapter.hpp \
      -e '1i#include <DD4hep/Fields.h>'
    substituteInPlace CMakeLists.txt \
      --replace-warn '_acts_edm4hep_version 0.' '_acts_edm4hep_version 1.0) #'
  '';

  nativeBuildInputs = [
    cmake
  ];
  propagatedBuildInputs = [
    eigen
  ];
  buildInputs = [
    boost
    dd4hep
    fmt
    hepmc3
    nlohmann_json
    python3
    python3.pkgs.hatchling
    python3.pkgs.numpy
    python3.pkgs.particle
    python3.pkgs.pybind11
    python3.pkgs.sympy
    root
    onetbb
  ];

  dfelibs = fetchFromGitHub {
    owner = "acts-project";
    repo = "dfelibs";
    rev = "refs/tags/v20200416";
    hash = "sha256-05SyOw15QzEBbpyhU9er0rr4i5PCWKjBIedfTl55gGk=";
  };

  cmakeFlags = [
    "-DCMAKE_CXX_STANDARD=23"
    "-DACTS_BUILD_EXAMPLES=ON"
    "-DACTS_BUILD_PLUGIN_DD4HEP=ON"
    "-DACTS_BUILD_PLUGIN_JSON=ON"
    "-DACTS_BUILD_PLUGIN_ROOT=ON"
    "-DACTS_BUILD_EXAMPLES_DD4HEP=ON"
    "-DACTS_BUILD_EXAMPLES_GEANT4=ON"
    "-DACTS_BUILD_EXAMPLES_PYTHON_BINDINGS=ON"
    "-DACTS_BUILD_PYTHON_BINDINGS=ON"
    "-DACTS_BUILD_EXAMPLES_ROOT=ON"
    "-DACTS_USE_SYSTEM_BOOST=ON"
    "-DACTS_USE_SYSTEM_EIGEN3=ON"
    "-DACTS_USE_SYSTEM_NLOHMANN_JSON=ON"
    "-DACTS_USE_SYSTEM_PYBIND11=ON"
    "-DACTS_USE_SYSTEM_LIBS=ON"
    "-DFETCHCONTENT_SOURCE_DIR_DFELIBS=${dfelibs}"
    "-DPython_FIND_FRAMEWORK=NEVER" # fix for missing sandboxing on GitHub actions
  ];

  postInstall = ''
    mkdir -p "$(dirname "$out/${python3.sitePackages}")"
    ln -s "$out/python" "$out/${python3.sitePackages}"
  '';

  env.NIX_CFLAGS_COMPILE = lib.optionalString stdenv.cc.isClang "-Wno-error=missing-template-arg-list-after-template-kw";

  meta = with lib; {
    description = "Experiment-independent toolkit for (charged) particle track reconstruction in (high energy) physics experiments implemented in modern C++";
    license = licenses.mpl20;
    homepage = "https://github.com/acts-project/acts";
    platforms = platforms.unix;
    maintainers = with maintainers; [ veprbl ];
  };
})
