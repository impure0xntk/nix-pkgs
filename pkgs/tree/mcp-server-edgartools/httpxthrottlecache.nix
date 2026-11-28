{
  lib,
  buildPythonPackage,
  fetchurl,
  httpx2,
  aiofiles,
  filelock,
  pyrate-limiter,
}:
buildPythonPackage rec {
  pname = "httpxthrottlecache";
  version = "0.7.0";
  format = "wheel";

  # Upstream builds with uv-dynamic-versioning, so no usable sdist version;
  # take the pure-python wheel instead.
  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/12/b0/750280a4b9fee413584cabf972acf2fb99b58c1b7faf476667a424e76c1d/httpxthrottlecache-0.7.0-py3-none-any.whl";
    hash = "sha256-3PwrgOLD6VSRqgpf+eWt64gGBvFPoKYM5o4nURqnuXI=";
  };

  propagatedBuildInputs = [
    httpx2
    aiofiles
    filelock
    pyrate-limiter
  ];

  doCheck = false;

  pythonImportsCheck = ["httpxthrottlecache"];

  meta = {
    description = "Rate limiting and caching transports for HTTPX";
    homepage = "https://github.com/paultiq/httpxthrottlecache";
    license = lib.licenses.mit;
  };
}
