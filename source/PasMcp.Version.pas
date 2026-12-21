unit PasMcp.Version;

{
  The product version and the floor on the sibling PasTree library.

  PasTreeMcpVersion moves on EVERY commit - PATCH mechanically, MINOR for a
  new tool or a changed tool contract. The server reports it in its MCP
  `serverInfo`, in the log banner and in `pastree_status`, so a report from
  another machine says which build produced it.

  cMinPasTreeVersion is the oldest PasTree this server is known to work with.
  Raise it when a change here depends on a library fix whose absence would be
  SILENT (a wrong answer) rather than a compile error. Checked at startup.
}

interface

const
  PasTreeMcpVersion = '0.70.4';
  // 0.256.51: TPasSemaProject.AncestorOverloadsX - the ancestors' methods a
  // method's overload set joins, for change_plan's note (a compile error
  // without it).
  // 0.256.10: FindReferences lists a descendant's bare `inherited` running a
  // method (an Implicit hit, IsBareInheritedHit) and a parameter's uses from
  // either header that declares it - an older PasTree answers `references`
  // of a parameter asked at the class's declaration with no uses at all.
  // 0.228.1: the index's hints and warnings (ReportOptions, 0.218.0 -
  // 0.226.6; TPasDProj.WarnSwitches and CodePage - a compile error without
  // them). 0.226.7: a module run over text-demoted units, which every edit
  // here is, no longer raises an access violation in the hints pass.
  // 0.228.0: the bodies below a unit's first error are judged - without it
  // one error anywhere in a unit under edit silences the rows below it,
  // and `diagnostics`' note says otherwise. 0.228.1: making a light unit
  // full with hints on no longer counts its inline routines as changed -
  // System's promotion was refused, and `callees TObject.Free` found no
  // implementation.
  // 0.213.0: locals of a routine (uoLocals with types, a workspace overload
  // passing options) used only by dead nested routines or a dead local's
  // declaration are rows made by them; a local constant or type is no longer
  // its own use (a wrong "used" before).
  // 0.212.2: an interface variable or typed constant of a unit inside a
  // .dcp is read with its type (__PasTreeUnresolved before).
  // 0.212.1: lint's unused-uses rows with a By no longer raise an access
  // violation when built by dcc 35.0 (an optimizer fault on an inline
  // for-in variable in TUsesLint.CheckUnit).
  // 0.212.0: SetPackages - a unit that exists only inside a required
  // package's .dcp resolves (a compile error without it).
  // 0.210.1: TPasImportGraph (unit_deps `root`), and RootsReaching no longer
  // hands a program the reach of the one walked before it - an older PasTree
  // answers "also taken in by" with programs that do not take the unit in.
  // 0.209.0: PasTree.SymbolEdit (lint's `apply` of unused-symbol rows) and
  // TPasUnusedSymbol.WriteSites - a compile error without them.
  // 0.207.0: a library's exported declaration is used, not a row (usExported,
  // a member of TPasUnusedSkip the skip texts below must match; a package's
  // units exported by default, TPasUnusedLibrary.PackagesInternal) - an
  // older PasTree lists them as rows with a doubt.
  // 0.206.0: FindUnusedUses' loAfterRows and TPasUnusedUse.By (lint's
  // unused-uses rows needed only by unused declarations).
  // 0.205.0: a library's exported declarations (TPasUnusedLibrary, the
  // Api of a row; lint's "exported" and "hosts").
  // 0.204.0: an interface's members weighed (a dispinterface's not:
  // usInterface), a class method only own interfaces name a row made by
  // them, and a parameter or local answered by CheckUnusedSymbols (a new
  // TPasUnusedSkip, usSignature, the skip texts below must match).
  // 0.203.0: a package's `procedure Register;` not weighed (usPackageRegister,
  // a member of TPasUnusedSkip the skip texts below must match), a doubt
  // down the whole chain of rows made by rows, fewer noise doubts.
  // 0.202.0: WeighRemovedTogether and TPasUsesGraph (lint's check of the
  // rows removed together, moved there), PasTree.UsesEdit (`apply`), and
  // FindUnusedSymbols' AInRowTypes overload (0.201.0) - a compile error
  // without them.
  // 0.199.1 before: a declaration bound more often than the reference search
  // places is used, and no nameless anonymous-method type is a row (without
  // it, false unused-symbol rows - a record helper's methods on the client
  // group).
  // 0.197.0 before: a bare inherited placed in the routine running it - a static
  // method only a dead descendant runs that way is a row (without it, a
  // verdict "used" where it is dead: the smoke's TPlainBox.Reset).
  // 0.196.0 before: TPasUnusedSymbol.How / By / Writes - the rows made by rows
  // and the fields only assigned (a compile error without them).
  // 0.194.0 before: TPasWorkspace.CheckUnusedSymbols, lint's `symbol` (a
  // compile error without it).
  // 0.182.0 before: PasTree.Sema.Lint.FindUnusedSymbols and
  // TPasWorkspace.FindUnusedSymbols, lint's unused-symbol (a compile error
  // without them).
  // 0.181.0 before: TPasWorkspace.EnsureFiles, which lint makes the units
  // a removal's answer needs full through, in one query (a compile error
  // without it).
  // 0.179.2 before: TPasSemaProject.DcuTextFilter, which --format-dcu sets on every
  // analysis (a compile error without it), and F5's wrapping and alignment
  // fields of TPasFormatOptions, which `format`'s `options` take.
  // 0.178.0 before: the formatter - PasFormatEdits, PasFormatRangeEdits (range mode
  // and include files, F6) and the defaults tuned in F3, which `format`
  // answers with (a compile error without the range mode).
  // 0.145.0 before: nkAmbiguous and AmbigReadingOf - `F(Gen<A, B>(D))` is one node
  // whose head is a call only when the model reads it as type arguments (a
  // compile error without them).
  // 0.129.0 before: NamedDeclRoot and ScopeOwner - the name lists' one rule, nested
  // routines and a body's types included (a compile error without them).
  // 0.124.0 before: a search by name completes itself in light mode (EnsureFind -
  // DemandFind; the units nobody loaded, NotLoadedFiles): `find` lists what
  // a full analysis lists, where an older PasTree misses the declarations of
  // library implementation sections (a silent light gap).
  // 0.123.0 before: the graph past the loaded models (NotLoadedImports,
  // NotLoadedUses, ScanNotLoaded) for lint's own reach, and a directive in
  // a `uses` clause spelling its words again (a light `defines` short).
  // 0.122.0 before: a unit's references and its rename through the workspace
  // (FindUnitReferences, PlanUnitRename), and a property's overrides whose
  // demand was empty before (a silent light gap).
  // 0.121.0 before: the tools ask through TPasWorkspace (0.120.0), whose queries
  // make the light units an answer needs full - and PlanRename's AInactive
  // overload (0.121.0). An older PasTree has no workspace (a compile error)
  // or a workspace whose demand misses a family (a silent light gap).
  // 0.117.1 before: light mode, promotion, LintPromotions (0.31.0).
  cMinPasTreeVersion = '0.256.51';

// 'pastree-mcp 0.1.0 (PasTree 0.50.1), built 2026-09-25 15:00' - the first
// line of every log.
function PasMcpVersionBanner: string;

// Raises when the linked PasTree is older than cMinPasTreeVersion.
procedure CheckPasTreeVersion;

// When this process started - `status` names it beside the pid.
function ProcessStarted: TDateTime;

implementation

uses
  System.SysUtils,
  PasTree.Version;

var
  GStarted: TDateTime;
  // Read at startup: build.bat renames a running exe aside and puts the new
  // one at its path, so read later it would be the next build's stamp.
  GBuiltOn: string;

function PasMcpVersionBanner: string;
begin
  Result := Format('pastree-mcp %s (PasTree %s), built %s',
    [PasTreeMcpVersion, PasTreeVersion, GBuiltOn]);
end;

procedure CheckPasTreeVersion;
begin
  if CompareVersions(PasTreeVersion, cMinPasTreeVersion) < 0 then
    raise Exception.CreateFmt(
      'PasTree %s is older than the required %s - update ../object-pascal-tree',
      [PasTreeVersion, cMinPasTreeVersion]);
end;

function ProcessStarted: TDateTime;
begin
  Result := GStarted;
end;

initialization
  GStarted := Now;
  GBuiltOn := BinaryBuiltOn(ParamStr(0));

end.
