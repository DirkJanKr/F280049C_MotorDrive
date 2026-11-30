import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
tc=1.78; rd=0.10; sh=0.27; rs=0.20
t=0; ev=[]
ev.append(('','nodes',t,rd,'#9db4c0')); t+=rd
ev.append(('MSB','comp',t,tc,'#e07a5f')); t+=tc
for k in range(2,13):
    ev.append((str(k),'comp',t,tc,'#f2cc8f')); t+=tc
ev.append(('Short','nodes',t,sh,'#9db4c0')); t+=sh
ev.append(('Offset','comp',t,tc,'#81b29a')); t+=tc
ev.append(('Reset','nodes',t,rs,'#9db4c0')); t+=rs
end=t
lanes={'Reservoir C RSV':3,'CDAC':2,'Comparator':1,'Summing nodes':0}
fig,ax=plt.subplots(figsize=(13,3.6),dpi=150)
def bar(lane,s,w,c,txt,fs=7,col='black'):
    ax.barh(lanes[lane],w,left=s,height=0.6,color=c,edgecolor='white')
    if txt: ax.text(s+w/2,lanes[lane],txt,ha='center',va='center',fontsize=fs,color=col)
for name,l,s,w,c in ev:
    bar('Comparator' if l=='comp' else 'Summing nodes',s,w,c,name)
# memory cells connected
bar('Summing nodes',rd,end-rs-sh-tc-rd,'#dfe7ec','memory cells and CDAC steps connected (charge sharing)')
# CDAC
bar('CDAC',0,0.92,'#3d405b','share',7,'white'); bar('CDAC',0.92,0.26,'#6d6875','')
ax.annotate('3 halvings',(1.05,2.3),(2.3,2.75),fontsize=7,arrowprops=dict(arrowstyle='-',lw=0.6))
ax.annotate('read',(0.05,0.3),(0.6,-0.45),fontsize=7,arrowprops=dict(arrowstyle='-',lw=0.6))
for k in range(11):
    s=rd+tc*(k+1); bar('CDAC',s,0.16,'#e07a5f','')
ax.text(rd+tc+0.25,1.62,'one capacitor per step; settles in ≤ 0.16 ns inside the ≈ 0.76 ns reset window',fontsize=7,va='center')
bar('CDAC',end-rs,rs,'#9db4c0','')
# reservoir
bar('Reservoir C RSV',0,0.92,'#3d405b','share',7,'white'); bar('Reservoir C RSV',0.92,12.5,'#c9c9e0','recharge by I CHG, 12.5 ns (Guo); reset of C RSV before it not confirmed')
ax.axvline(rd+tc,color='#e07a5f',ls='--',lw=0.8); ax.text(rd+tc+0.1,3.45,'end of MSB: CDAC ready',fontsize=7,ha='left')
ax.axvline(25,color='black',lw=1.2); ax.text(25,3.45,'25 ns',fontsize=8,ha='center')
ax.axvspan(end,25,color='#f4f1de'); ax.text((end+25)/2,0.5,f'margin\n{25-end:.1f} ns',fontsize=7,ha='center',va='center')
ax.set_yticks(list(lanes.values())); ax.set_yticklabels(list(lanes.keys()),fontsize=8)
ax.set_xlim(0,25.6); ax.set_ylim(-0.5,3.7); ax.set_xlabel('time in one conversion (ns)',fontsize=8)
ax.tick_params(axis='x',labelsize=7)
for s in ['top','right']: ax.spines[s].set_visible(False)
ax.set_title(f'One Zaan conversion, first estimate: 13 comparator cycles of {tc} ns (Wang 2026, post-layout) plus read, short and reset = {end:.1f} ns',fontsize=9,loc='left')
plt.tight_layout(); plt.savefig('/home/user/F280049C_MotorDrive/Zaan_MATLAB/notes/zaan_timeline_estimate.png'); print(end)
