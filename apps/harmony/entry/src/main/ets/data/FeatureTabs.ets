export interface FeatureTabData {
  eyebrow: string;
  title: string;
  phase: string;
  description: string;
}

export const FEATURE_TABS: FeatureTabData[] = [
  {
    eyebrow: 'VEHICLE STATUS',
    title: '控车',
    phase: '只读',
    description: '查看门锁、车窗、空调与胎压的当前状态。锁车、解锁、温控等写操作等待协议与车型能力验证。'
  },
  {
    eyebrow: 'CHARGING & ENERGY',
    title: '充电',
    phase: '只读',
    description: '当前电量、续航、油量与充电状态。充电启停、上限和预约保持关闭；未返回的字段显示为未知。'
  },
  {
    eyebrow: 'DRIVING SNAPSHOT',
    title: '报告',
    phase: '快照',
    description: '基于当前云端快照的车辆体检。历史行程、驾驶行为与智驾报告尚未接入，不生成模拟评分。'
  },
  {
    eyebrow: 'VEHICLE ACCESS',
    title: '钥匙',
    phase: '只读',
    description: '当前车辆访问状态与车辆档案。数字钥匙、蓝牙 / UWB 控车和临时分享尚未纳入当前协议。'
  },
  {
    eyebrow: 'SECURITY & LOCATION',
    title: '安防',
    phase: '只读',
    description: '当前车辆位置与安全状态。哨兵、电子围栏、告警时间线和摄像头等待接口验证。'
  }
];
