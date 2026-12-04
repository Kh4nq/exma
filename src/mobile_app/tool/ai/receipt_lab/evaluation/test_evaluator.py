import unittest,copy,json,pathlib
import evaluator as E
def f(value,state='visible'):return {'state':state,'value':value}
def fixture():
    ts=[{'source':[0,0,i],'box':[i*10,0,i*10+8,8],'text':str(i)} for i in range(2)]
    gt={'id':'01','items':[{'id':'gt-1','fields':{'name':f('Item'),'quantity':f('1'),'unit_price':f('10'),'line_total':f('10')}}],
      'fields':{'merchant':f('M'),'purchase_date':f('2020-01-01'),'subtotal':f(None,'absent'),'total':f('10')}}
    r={'items':[{'name':'Item','quantity':'1','unit_price_vnd':10,'line_total_vnd':10,'needs_review':False}],
      'rows':[{'bands':[0]}],'layout':{'bands':[{'tokens':ts}]},'merchant':'M','purchase_date':'2020-01-01','printed_vnd':10,'status':'readyForReview'}
    a={'items':[{'tokens':ts}],'scope_polygon':None,'partial_name_refs':[]}
    return gt,{'id':'01','variant':'before','error':None,'result':r},a
class Tests(unittest.TestCase):
 def test_perfect(self):
    g,c,a=fixture();x=E.evaluate_case(g,c,a);m=E.aggregate([x]);self.assertEqual((x['tp'],x['fp'],x['fn']),(1,0,0));self.assertEqual(m['full_row_exact_fully_scorable']['rate'],1)
 def test_missing_items_stay_in_field_denominator(self):
    g,c,a=fixture();c['result']['items']=[];c['result']['rows']=[];m=E.aggregate([E.evaluate_case(g,c,a)]);self.assertEqual(m['items']['fn'],1)
    for fs in m['field_accuracy_visible_end_to_end'].values():self.assertEqual((fs['correct'],fs['denominator'],fs['missed_item']),(0,1,1))
 def test_duplicate_predictions_not_double_credit(self):
    g,c,a=fixture();c['result']['items']*=2;c['result']['rows']*=2;x=E.evaluate_case(g,c,a);self.assertEqual((x['tp'],x['fp'],x['fn']),(1,1,0));self.assertEqual(x['matches'][0]['pred_index'],0);self.assertTrue(x['matches'][0]['ambiguous'])
 def test_wrong_money_does_not_improve_or_break_matching(self):
    g,c,a=fixture();original=E.evaluate_case(g,c,a)['matches'][0]['pred_index'];c['result']['items'][0].update(unit_price_vnd=999,line_total_vnd=999);x=E.evaluate_case(g,c,a);m=E.aggregate([x]);self.assertEqual(x['matches'][0]['pred_index'],original);self.assertEqual(m['money']['wrong_populated_unit_price_or_line_total_fields'],2);self.assertEqual(m['review']['known_wrong_without_review'],1)
 def test_name_money_quantity_all_can_be_wrong_and_identity_still_matches(self):
    g,c,a=fixture();c['result']['items'][0].update(name='Wrong',quantity='7',unit_price_vnd=999,line_total_vnd=6993);self.assertEqual(E.evaluate_case(g,c,a)['tp'],1)
 def test_unreadable_not_absent_or_zero(self):
    g,c,a=fixture();g['items'][0]['fields']['quantity']=f(None,'unreadable');x=E.evaluate_case(g,c,a);m=E.aggregate([x]);self.assertEqual(m['field_accuracy_visible_end_to_end']['quantity']['denominator'],0);self.assertEqual(x['matches'][0]['fields']['quantity']['status'],'unscorable_populated');self.assertFalse(x['matches'][0]['full_row_eligible'])
 def test_absent_requires_blank_and_existing_item(self):
    g,c,a=fixture();g['items'][0]['fields']['unit_price']=f(None,'absent');x=E.evaluate_case(g,c,a);self.assertEqual(x['matches'][0]['fields']['unit_price']['status'],'unexpected_value');c['result']['items'][0]['unit_price_vnd']=None;self.assertTrue(E.evaluate_case(g,c,a)['matches'][0]['fields']['unit_price']['correct'])
 def test_exact_decimal_and_vietnamese_normalization(self):
    self.assertTrue(E.same('1.00','1','quantity'));self.assertTrue(E.same('2472.73',2472.73,'line_total'));self.assertFalse(E.same('Cà phê','Ca phe','name'));self.assertEqual(E.folded('Cà phê'),'ca phe')
 def test_partial_name_no_full_exact_claim(self):
    g,c,a=fixture();a['partial_name_refs']=['gt-1'];x=E.evaluate_case(g,c,a);self.assertFalse(x['matches'][0]['fields']['name']['scorable']);self.assertEqual(E.aggregate([x])['field_accuracy_visible_end_to_end']['name']['denominator'],0)
 def test_partial_year_no_century_inference(self):
    g,c,a=fixture();g['fields']['purchase_date']=f('01/01/20');x=E.evaluate_case(g,c,a);self.assertFalse(x['metadata']['purchase_date']['scorable']);self.assertTrue(x['metadata']['purchase_date']['observed_components_correct'])
 def test_out_of_scope_not_false_positive(self):
    g,c,a=fixture();a['scope_polygon']=[[100,100],[200,100],[200,200],[100,200]];x=E.evaluate_case(g,c,a);self.assertEqual(x['fp'],0);self.assertEqual(x['ignored_out_of_scope'],[0]);self.assertEqual(x['fn'],1)
 def test_global_assignment_not_greedy(self):
    self.assertEqual(E.assignment([[-1000.9,-1000.8,0,0],[-1000.7,1000000,0,0]]),[(0,1),(1,0)])
 def test_multiple_identical_gt_items_use_source_identity(self):
    g,c,a=fixture();g['items'].append(copy.deepcopy(g['items'][0]));g['items'][1]['id']='gt-2';ts=[{'source':[1,0,i],'box':[i*10,30,i*10+8,38],'text':str(i)} for i in range(2)];a['items'].append({'tokens':ts});c['result']['layout']['bands'].append({'tokens':ts});c['result']['rows'].append({'bands':[1]});c['result']['items'].append(copy.deepcopy(c['result']['items'][0]));x=E.evaluate_case(g,c,a);self.assertEqual([(m['gt_index'],m['pred_index']) for m in x['matches']],[(0,0),(1,1)])
 def test_corrected_not_counted_twice(self):
    g,c,a=fixture();after=copy.deepcopy(c);after['variant']='after';x=E.run({'receipts':[g]},{'records':{'01/before':a,'01/after':a}},{'cases':[c,after]},{'01':'easy'});self.assertEqual(x['main_originals']['items']['tp'],1);self.assertEqual(x['corrected_separate']['items']['tp'],1)
 def test_subtotal_is_not_payable_total(self):
    g,c,a=fixture();g['fields']['subtotal']=f('10');g['fields']['total']=f('8');x=E.evaluate_case(g,c,a);self.assertFalse(x['metadata']['total']['correct']);self.assertTrue(x['metadata']['printed_total_equals_subtotal_only'])
 def test_input_not_mutated(self):
    g,c,a=fixture();before=copy.deepcopy((g,c,a));E.evaluate_case(g,c,a);self.assertEqual((g,c,a),before)
 def test_missing_source_evidence_requires_adapter(self):
    g,c,a=fixture();c['result']['rows']=[]
    with self.assertRaises(ValueError):E.run({'receipts':[g]},{'records':{'01/before':a}},{'cases':[c]},{'01':'easy'})
 def test_missing_or_duplicate_capture_rejected(self):
    g,c,a=fixture()
    for cases in [[],[c,c]]:
     with self.assertRaises(ValueError):E.run({'receipts':[g]},{'records':{'01/before':a}},{'cases':cases},{'01':'easy'})
 def test_parser_exception_retains_false_negative_and_field_denominator(self):
    g,c,a=fixture();c['error']='synthetic parser exception';x=E.run({'receipts':[g]},{'records':{'01/before':a}},{'cases':[c]},{'01':'easy'});self.assertEqual(x['main_originals']['items']['fn'],1);self.assertEqual(x['main_originals']['field_accuracy_visible_end_to_end']['name']['denominator'],1)
if __name__=='__main__':
 unittest.main(verbosity=2)
