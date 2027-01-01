local secret = {}

secret.globs = {
  '.env*',
  '*.env',
  '*.{tfvars,tfvars.json}',
  '*.tfstate*',
  '*.sops.*',
  '*.{pem,key,p12,pfx,age,dec,enc,gpg,pgp,asc}',
  'id_{rsa,dsa,ecdsa,ecdsa_sk,ed25519,ed25519_sk}',
  '*kubeconfig',
  'service{-,_}account*.json',
  '{.netrc,.npmrc,npmrc,.pypirc,.pgpass,.my.cnf,.htpasswd}',
  'rclone.conf',
  '{.vault-token,.git-credentials,auth.json,identities.txt}',
  '{secret,secrets,credentials,*-secrets,*_secrets}.{yaml,yml,json,toml,ini,txt}',
  '**/{.ssh,.gnupg,.aws,.kube,secrets,sops-nix,sops/age}/**',
  '**/{secrets.d,nix-secrets,nix-secrets.d,nix-secrets-for-users*}/**',
  '**/share/{gnupg,ssh}/**',
  '**/.docker/config.json',
  '**/.config/{docker,gcloud,gh}/**',
}
local patterns = vim.tbl_map(function(glob)
  return vim.glob.to_lpeg(glob:find('/') and glob or '**/' .. glob)
end, secret.globs)

---@param path string
---@return boolean
local function listed(path)
  path = vim.fs.normalize(path):lower()
  return vim.fs.basename(path):find('^id_[%w_]+$') ~= nil
    or vim.iter(patterns):any(function(pattern)
      return pattern:match(path) ~= nil
    end)
end

---@param path string
---@return boolean
function secret.matches(path)
  if vim.env.NVIM_SECRET then return true end
  if path == '' then return false end
  path = vim.fs.abspath(path)
  local real = vim.uv.fs_realpath(path)
  return listed(path) or (real ~= nil and listed(real))
end

---@param buf integer
---@return boolean
function secret.is_secret(buf)
  return vim.b[buf].secret == true
    or secret.matches(vim.api.nvim_buf_get_name(buf))
end

return secret
