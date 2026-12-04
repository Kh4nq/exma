"""Create an exact-anchor, reversible instrumentation overlay; never edit product source.
This recipe targets the P02A parser revision. It fails closed if anchors have drifted.
"""
import argparse, pathlib, json, shutil, difflib, urllib.parse

p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--mobile-root',type=pathlib.Path,required=True)
p.add_argument('--package-config',type=pathlib.Path,required=True)
p.add_argument('--output',type=pathlib.Path,required=True)
a=p.parse_args()
source=a.mobile_root.resolve(); config_path=a.package_config.resolve(); RUN=a.output.resolve()
if RUN.exists(): raise FileExistsError('Use a new output directory')
if RUN.is_relative_to(source): raise ValueError('Overlay must be outside the mobile source tree')
RUN.mkdir(parents=True)
shutil.copytree(source/'lib',RUN/'instrumented/lib')
base=RUN/'instrumented/lib/features/smart_ai/receipt'
original={p.name:p.read_text(encoding='utf-8') for p in base.glob('*.dart')}
edits=[]
def replace(name,old,new,count=1):
    p=base/name;s=p.read_text(encoding='utf-8')
    if s.count(old)!=count: raise ValueError((name,'source anchor mismatch',old[:100]))
    p.write_text(s.replace(old,new),encoding='utf-8');edits.append((name,old,new,count))
def ins(name,anchor,statement):replace(name,anchor,statement+'\n'+anchor)
L='layout_receipt_parser.dart';C='receipt_table_columns.dart';V='vietnamese_receipt_parser.dart'
helper=r'''
// P02A instrumentation-only overlay; never used by the product composition.
void Function(String, Map<String, Object?>)? receiptTraceSink;
void _trace(String event, Map<String, Object?> Function() data) {
  final sink = receiptTraceSink;
  if (sink != null) sink(event, data());
}
Map<String,Object?> _traceRow(_SpatialRow r) => {
 'band':r.band.text,'bands':r.bands.map((b)=>b.text).toList(), 'y':r.band.y,
 'name':r.name,'name_x':r.nameX,'used':r.used,'standalone':r.standaloneName,
 'numbers':r.numbers.map((n)=>{'text':n.text,'x':n.x,'center':n.center,'role':n.role?.name}).toList(),
 'issues':r.issues.toList(),
};
List<Map<String,Object?>> _traceLabels(List<_ColumnLabel> labels) => labels.map((l)=>{'role':l.role.name,'x':l.x}).toList();
'''
# insert after part declarations, so Dart library directives keep their order
replace(V,"part 'receipt_table_columns.dart';","part 'receipt_table_columns.dart';\n"+helper)
replace(L,'    if (layout == null) return _textFallback(legacy, raw);',"    if (layout == null) { _trace('branch',()=>{'branch':'text_fallback','reason':'no_layout'}); return _textFallback(legacy, raw); }")
ins(L,'    final candidates = <_SpatialRow>[];',"    _trace('header_selected',()=>{'header_index':headerIndex,'headers':_traceLabels(headers),'glyph_height':layout.glyphHeight});")
replace(L,'      if (index == headerIndex) continue;',"      if (index == headerIndex) { _trace('boundary',()=>{'band':index,'text':band.text,'decision':'table_header'}); continue; }")
ins(L,'        if (_knownReceiptHeader(line, label)) metadata.add(line);',"        _trace('boundary',()=>{'band':index,'text':line,'decision':'pre_header'});")
ins(L,'        footer = true;',"        _trace('boundary',()=>{'band':index,'text':line,'decision':'summary','rank':totalRank});")
ins(L,'        notes.add((kind: ReceiptNoteKind.payment, rawLine: line));',"        _trace('boundary',()=>{'band':index,'text':line,'decision':'payment'});")
ins(L,'        notes.add((kind: ReceiptNoteKind.adjustment, rawLine: line));',"        _trace('boundary',()=>{'band':index,'text':line,'decision':'adjustment'});")
ins(L,'        metadata.add(line);',"        _trace('boundary',()=>{'band':index,'text':line,'decision':'metadata'});")
replace(L,"      } else if (footer) {\n        notes.add", "      } else if (footer) {\n        _trace('boundary',()=>{'band':index,'text':line,'decision':'after_footer_unparsed'});\n        notes.add")
ins(L,'        candidates.add(_readBand(band, layout, headers));',"        _trace('boundary',()=>{'band':index,'text':line,'decision':'item_candidate'});")
ins(L,'    notes.addAll(metaNotes);',"    _trace('metadata',()=>{'input':metadata,'merchant':meta.merchantGuess,'date':meta.purchaseDateGuess});")
ins(L,'      return _textFallback(legacy, raw, layout: layout);',"      _trace('branch',()=>{'branch':'text_fallback','reason':'no_headers_and_all_candidates_without_numbers'});")
ins(L,'    _prepareRows(candidates, headers, layout, notes);',"    _trace('branch',()=>{'branch':'spatial','candidate_count':candidates.length,'printed_total':printedTotal,'total_band':selectedTotalIndex});")
ins(L,'    if (headers.isEmpty) {',"    _trace('rows_selected',()=>{'rows':rows.map(_traceRow).toList(),'all_candidates':candidates.map(_traceRow).toList()});")
ins(L,'    var computed = BigInt.zero;',"    _trace('columns_complete',()=>{'rows':rows.map(_traceRow).toList()});")
ins(L,'      int? calculated;',"      _trace('field_resolution',()=>{'row':_traceRow(row),'name':name,'quantity':qty?.value,'unit_price':price,'observed_total':observed,'reasons':reasons.map((r)=>r.name).toList()});")
replace(L,'        if (matches.length == 1) return matches.single.text;',"        _trace('field_lookup',()=>{'band':row.band.text,'role':role.name,'matches':matches.map((n)=>n.text).toList(),'decision':matches.length==1?'single_match':'not_single_match'});\n        if (matches.length == 1) return matches.single.text;")
ins(L,'    final before = fragment.band.y < band.y;',"    _trace('group_attach',()=>{'anchor':_traceRow(this),'fragment':_traceRow(fragment)});")
# Header decision uses exactly the existing predicate once.
replace(L,"  return !band.tokens.any((token) => _money(token.text) != null) &&", "  final accepted = !band.tokens.any((token) => _money(token.text) != null) &&")
replace(L,"              labels.any((label) => label.role == _Role.name));\n}","              labels.any((label) => label.role == _Role.name));\n  _trace('header_test',()=>{'text':band.text,'labels':_traceLabels(labels),'accepted':accepted});\n  return accepted;\n}")
ins(L,'  final names = <String>[];',"  _trace('cell_reconstruction',()=>{'band':band.text,'skip_text':skipText,'cells':cells.map((c)=>c.map((t)=>{'text':t.text,'box':[t.box.left,t.box.top,t.box.right,t.box.bottom],'source':[t.source.block,t.source.line,t.source.element]}).toList()).toList()});")
ins(L,'  final remainder = numbers.where((n) => n.role == null).singleOrNull;',"  _trace('numeric_cells',()=>{'band':band.text,'name':names.join(' '),'numbers':numbers.map((n)=>{'text':n.text,'x':n.x,'center':n.center,'role':n.role?.name}).toList()});")
# Item grouping: record each actual evaluated predicate + early gate outcomes.
replace(L,"    if (row.used ||\n        row.numbers.isNotEmpty ||\n        x == null ||\n        (x - nameColumn).abs() > height * 1.8) continue;", "    if (row.used ||\n        row.numbers.isNotEmpty ||\n        x == null ||\n        (x - nameColumn).abs() > height * 1.8) { _trace('group_gate_reject',()=>{'row':_traceRow(row),'name_column':nameColumn,'height':height,'used':row.used,'numeric_count':row.numbers.length,'x':x}); continue; }")
ins(L,'  if (anchors.isEmpty || nameStarts.isEmpty) {',"  _trace('group_anchors',()=>{'anchors':anchors.map(_traceRow).toList(),'name_starts':nameStarts,'has_header':hasHeader});")
replace(L,'      return gap.abs() <= height * 1.75 &&','      final accepted = gap.abs() <= height * 1.75 &&')
replace(L,"              (anchor.band.y - other.band.y) * (row.band.y - other.band.y) < 0);", "              (anchor.band.y - other.band.y) * (row.band.y - other.band.y) < 0);\n      _trace('group_candidate',()=>{'row':row.band.text,'anchor':anchor.band.text,'gap':gap,'indentation':indentation,'height':height,'parenthetical':parenthetical,'starts_modifier':startsModifier,'accepted':accepted});\n      return accepted;")
ins(L,'      for (final anchor in possible.take(2)) {',"      _trace('group_decision',()=>{'row':row.band.text,'decision':'ambiguous_nearest','possible':possible.map(_traceRow).toList()});")
ins(L,'      final winner = possible.first;',"      _trace('group_decision',()=>{'row':row.band.text,'decision':'attach','possible':possible.map(_traceRow).toList()});")
ins(L,'      row.standaloneName = true;\n    }\n  }\n}',"      _trace('group_decision',()=>{'row':row.band.text,'decision':'standalone','possible':possible.map(_traceRow).toList(),'ambiguous_band':row.band.ambiguous});")
# Unlabeled inference gates, tracks and actual assignments.
replace(L,'  if (plain.length < 2) return;',"  _trace('unlabeled_eligible',()=>{'rows':rows.map(_traceRow).toList(),'eligible':plain.map(_traceRow).toList()});\n  if (plain.length < 2) { _trace('unlabeled_exit',()=>{'reason':'plain_count_lt_2','count':plain.length}); return; }")
replace(L,'  if (complete.length < 2) return;',"  if (complete.length < 2) { _trace('unlabeled_exit',()=>{'reason':'three_cell_complete_count_lt_2','count':complete.length}); return; }")
ins(L,'  if (tracks[1] - tracks[0] < tolerance ||',"  _trace('unlabeled_tracks',()=>{'tracks':tracks,'tolerance':tolerance,'complete':complete.map(_traceRow).toList()});")
replace(L,'    return;\n  final assignments = <(int, int, int, int)>[];',"    { _trace('unlabeled_exit',()=>{'reason':'track_spacing_or_alignment_gate'}); return; }\n  final assignments = <(int, int, int, int)>[];")
ins(L,'      if (consistent * 2 >= complete.length && informative > 0)',"      _trace('unlabeled_hypothesis',()=>{'quantity_track':q,'price_track':p,'total_track':t,'consistent':consistent,'informative':informative,'complete_count':complete.length});")
replace(L,'      assignments.length > 1 && assignments[0].$4 == assignments[1].$4) return;',"      assignments.length > 1 && assignments[0].$4 == assignments[1].$4) { _trace('unlabeled_exit',()=>{'reason':'no_assignment_or_tied_best','assignments':assignments.map((a)=>[a.$1,a.$2,a.$3,a.$4]).toList()}); return; }")
ins(L,'  final (q, p, t, _) = assignments.first;',"  _trace('unlabeled_winner',()=>{'assignments':assignments.map((a)=>[a.$1,a.$2,a.$3,a.$4]).toList()});")
# Header-based track/hypothesis trace.
replace(C,'  if (plain.isEmpty || labeled.isEmpty) return;',"  _trace('column_eligibility',()=>{'rows':rows.map((r)=>{'row':_traceRow(r),'eligible':plain.contains(r)}).toList(),'labeled':_traceLabels(labeled),'numeric_role_count':_numericRoles.length});\n  if (plain.isEmpty || labeled.isEmpty) { _trace('column_exit',()=>{'reason':'empty_plain_or_labels'}); return; }")
ins(C,'  if (coherent.isEmpty ||',"  _trace('numeric_tracks',()=>{'tracks':tracks.map((t)=>{'center':t.center,'right':t.right}).toList(),'tolerance':tolerance,'coherent':coherent.map(_traceRow).toList(),'complete':complete.map(_traceRow).toList()});")
# two anchored fallbacks have distinct real branch locations
replace(C,"    _assignAnchoredCells(plain, labeled, height);\n    return;\n  }\n\n  final anchors", "    _trace('column_fallback',()=>{'reason':'coherence_gate'});\n    _assignAnchoredCells(plain, labeled, height);\n    return;\n  }\n\n  final anchors")
replace(C,'    if (anchored != count && !arithmeticSupport) continue;',"    _trace('column_hypothesis',()=>{'roles':roles.map((r)=>r.name).toList(),'position_score':position,'exact':exact,'conflict':conflict,'parsable':parsable,'coherent_count':coherent.length,'anchored':anchored,'count':count,'full_order':fullOrder,'arithmetic_support':arithmeticSupport,'eligible':anchored == count || arithmeticSupport});\n    if (anchored != count && !arithmeticSupport) continue;")
ins(C,'  if (hypotheses.isEmpty) {',"  _trace('column_scores',()=>{'hypotheses':hypotheses.map((h)=>{'roles':h.$1.map((r)=>r.name).toList(),'score':h.$2}).toList()});")
ins(C,'  for (final row in plain) {',"  _trace('column_contenders',()=>{'contenders':contenders.map((h)=>{'roles':h.$1.map((r)=>r.name).toList(),'score':h.$2}).toList()});")
ins(C,'      final closest = distances.first;',"      _trace('column_alignment',()=>{'row':row.band.text,'cell':entry.text,'distances':distances.map((d)=>[d.$1,d.$2]).toList(),'tolerance':tolerance,'height':height});")
ins(C,'      final possible = contenders.map((choice) => choice.$1[entry.key]).toSet();',"      _trace('column_placement',()=>{'row':row.band.text,'track':entry.key,'cells':entry.value.map((n)=>n.text).toList()});")
ins(C,'      if (possible.length == 1) {',"      _trace('column_possible_roles',()=>{'row':row.band.text,'track':entry.key,'roles':possible.map((r)=>r.name).toList()});")
ins(C,'      if (role != null) (slots[role] ??= []).add(cell);',"      _trace('anchored_cell',()=>{'row':row.band.text,'cell':cell.text,'role':role?.name});")
# Record and prove the overlay can be mechanically reversed to identical base.
for name in [V,L,C]:
    text=(base/name).read_text(encoding='utf-8'); reversed_text=text
    for n,old,new,count in reversed(edits):
        if n==name:
            if reversed_text.count(new)!=count: raise ValueError((name,'reverse anchor mismatch',new[:60]))
            reversed_text=reversed_text.replace(new,old)
    if reversed_text!=original[name]: raise ValueError((name,'reverse source mismatch'))
(RUN/'instrumentation.patch').write_text(''.join(''.join(difflib.unified_diff(original[n].splitlines(True),(base/n).read_text(encoding='utf-8').splitlines(True),fromfile='baseline/'+n,tofile='instrumented/'+n)) for n in [V,L,C]),encoding='utf-8')
(RUN/'transforms.json').write_text(json.dumps(edits,indent=2),encoding='utf-8')
config=json.loads(config_path.read_text(encoding='utf-8'))
for package in config['packages']:
    package['rootUri']=urllib.parse.urljoin(config_path.as_uri(),package['rootUri'])
    if package['name']=='exma_mobile':package['rootUri']=(RUN/'instrumented').as_uri()+'/'
(RUN/'package_config.json').write_text(json.dumps(config,indent=2),encoding='utf-8')
text=pathlib.Path(__file__).with_name('replay_geometry.dart').read_text(encoding='utf-8')
text=text.replace('args.length != 4','args.length != 5').replace('source-revision', 'source-revision on|off')
text=text.replace('      try {',"      final events = <Map<String,Object?>>[];\n      receiptTraceSink = args[4]=='on' ? (event,fields) { events.add({'event':event,...fields}); } : null;\n      try {")
text=text.replace("'error': null});", "'error': null, 'trace': events});")
(RUN/'replay_trace.dart').write_text(text,encoding='utf-8')
print('Overlay ready; reversible transformations:',len(edits))
