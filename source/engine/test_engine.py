import unittest
from analyse import inputs,profile,metrics,date,timedelta

class Outcomes(unittest.TestCase):
    def setUp(self):
        self.bars=[inputs(date(2025,1,1)+timedelta(days=i),100,200,50,101+i,30,idx=i) for i in range(8)]
    def test_rules(self):
        self.assertEqual(metrics(profile(self.bars)),[2,2,2,2,0])
    def test_outcome_not_forecast(self):
        arr=self.bars[:7]
        arr[-1]=(*arr[-1][:5],80,*arr[-1][6:])
        self.assertEqual(metrics(profile(arr)),[1,0,0,1,0])
    def test_low_activity(self):
        arr=self.bars[:7]
        arr[5]=(*arr[5][:6],2,0)
        self.assertFalse(profile(arr))
    def test_gaps(self):
        self.assertFalse(profile(self.bars[:2]+self.bars[3:]))
    def test_bad_data(self):
        self.assertIsNone(inputs(date.today(),0,1,1,1,3))
        self.assertIsNone(inputs(date.today(),2,1,1,1,3))
    def test_flat_outcome(self):
        arr=self.bars[:7]
        arr[-1]=(*arr[-1][:5],100,*arr[-1][6:])
        self.assertEqual(metrics(profile(arr)),[1,0,0,1,1])
if __name__=='__main__':unittest.main()

