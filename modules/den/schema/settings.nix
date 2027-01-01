{ den, lib, ... }:
let
  inherit (lib) mkOption types;
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  reserved = k: (den.classes or { }) ? ${k} || (den.attributes or { }) ? ${k};
  skipKey = isRoot: k: isStructuralKey k || (!isRoot && reserved k);

  hasOptions =
    v:
    builtins.isAttrs v && (v._type or null == "option" || lib.any hasOptions (builtins.attrValues v));
  collides =
    isRoot: k: v:
    !isRoot && reserved k && builtins.isAttrs v && hasOptions (v.settings or { });

  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  isChild =
    isRoot: k: v:
    (!(skipKey isRoot k) && hasSettingsDeep v) || collides isRoot k v;

  hasSettingsDeep =
    node:
    builtins.isAttrs node
    && (node ? settings || lib.any (k: isChild false k node.${k}) (builtins.attrNames node));

  nodeModule =
    path: node:
    let
      isRoot = path == [ ];
      own = reshape (node.settings or { });
      children = lib.filterAttrs (isChild isRoot) node;
    in
    {
      imports = own.imports or [ ];
      config = own.config or { };
      options =
        (own.options or { })
        // lib.mapAttrs (
          name: child:
          if collides isRoot name child then
            let
              kind = if (den.attributes or { }) ? ${name} then "Den attribute" else "class";
            in
            throw "den settings: aspect `${
              lib.concatStringsSep "." (path ++ [ name ])
            }` declares settings, but `${name}` is a registered ${kind}, so den reads it as that data and its settings would be dropped. Rename the aspect or the ${kind}."
          else
            mkOption {
              type = types.submodule (nodeModule (path ++ [ name ]) child);
              default = { };
              description = "Settings under ${name}";
            }
        ) children;
    };
  aspects = den.aspects or { };
  namespaces = lib.mapAttrs (_: ns: builtins.removeAttrs ns [ "_" ]) (den.ful or { });
  collisions = lib.intersectLists (builtins.attrNames aspects) (builtins.attrNames namespaces);
  rootTree =
    if collisions != [ ] then
      throw "den settings: namespace(s) collide with den.aspects: ${lib.concatStringsSep ", " collisions}"
    else
      aspects // namespaces;
in
{
  den.schema.conf.options.settings = mkOption {
    description = "Values for this entity's aspects, by aspect. Each aspect declares its own in `settings`.";
    default = { };
    type = types.submodule (nodeModule [ ] rootTree);
  };
}
