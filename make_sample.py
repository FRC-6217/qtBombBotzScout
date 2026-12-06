import json
from pathlib import Path
root=Path(__file__).parent
scouts=[(2941,'Erick','Althoff'),(92,'Graham','Bray'),(31,'Joe','Coyle'),(34,'Thomas','Coyle')]
teams=[(499,5275,'T.I.M.E.-Bots'),(570,2847,'The MegaHertz'),(136,2169,'KING TeC'),(42,3276,'TOOLCATS'),(484,2667,'Knights of The Valley'),(140,2823,'The Automatons'),(101,6217,'Bomb-Botz')]
objectives=[]
def number(i,name,label,hi,same='N'):
 objectives.append(dict(objectiveId=612+i,name=name,label=label,scoringType='Integer',lowRangeValue=0,highRangeValue=hi,sortOrder=i,sameLineAsPrevious=same))
def radio(i,name,label,choices,same='N',start=850):
 opts=[dict(objectiveValueId=start+j,integerValue=j,displayValue=v,sortOrder=j+1,sameLineAsPrevious='Y' if j else 'N') for j,v in enumerate(choices)]
 objectives.append(dict(objectiveId=612+i,name=name,label=label,scoringType='Radio Button',sortOrder=i,sameLineAsPrevious=same,ObjectivesValues=opts))
number(1,'aFuel','Fuel:',100);number(2,'aHpS','HP Shots:',20);number(3,'aHpM','Made:',20,'Y')
radio(4,'aClimb','Climb:',['None','Level1'],start=851)
radio(5,'aWin','Win Auto:',['No','Yes'],start=853)
number(6,'toFuel','Fuel:',300);number(7,'toPass','Pass:',300,'Y');number(8,'toHpS','HP Shots:',50);number(9,'toHpM','Made:',50,'Y')
radio(10,'toClimb','Climb:',['None','Level1','Level2','Level3'],start=855)
number(11,'toEGTime','Climb Time:',45)
radio(12,'toDefense','Defense (0=None, 1=Poor to 4=Great):',[str(i) for i in range(5)],start=859)
radio(13,'Rating','How would you rate the robot (0-10)? (Gracious Professionalism):',['Bypassed 0','Below...... 1','2','3','Average.. 4','5','6','Above...... 7','8','9','SuperBot 10'],start=864)
match=dict(matchId=17350,matchNumber='1',type='QM',dateTime='2026-11-21T09:30:00',Teams=[dict(teamId=tid,alliance=alliance,alliancePosition=pos) for alliance,ids in [('B',[499,570,136]),('R',[42,484,140])] for pos,tid in enumerate(ids,1)])
game=dict(gameId=11,gameYear=2026,gameName='Rebuilt',eventName='Minne Mini Regional',teamNumber=6217,teamName='Bomb-Botz',Scouts=[dict(scoutId=i,firstName=f,lastName=l) for i,f,l in scouts],Objectives=objectives,Teams=[dict(teamId=i,teamNumber=n,teamName=name) for i,n,name in teams],Matches=[match])
(root/'sample_config.json').write_text(json.dumps([game],indent=2)+'\n')
