export function relativeTime(iso: string): string {
  const then: number = new Date(iso).getTime();
  if (Number.isNaN(then)) {
    return '--';
  }

  const seconds: number = Math.max(0, Math.floor((Date.now() - then) / 1000));
  if (seconds < 60) {
    return '刚刚';
  }
  if (seconds < 3600) {
    return `${Math.floor(seconds / 60)} 分钟前`;
  }
  if (seconds < 86400) {
    return `${Math.floor(seconds / 3600)} 小时前`;
  }
  return `${Math.floor(seconds / 86400)} 天前`;
}

export function formatNumber(value: number): string {
  return value.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}

export function kpaToBar(value: number): string {
  return (value / 100).toFixed(1);
}

export function compactNumber(value: number): string {
  if (value % 1 === 0) {
    return value.toFixed(0);
  }
  return value.toFixed(1);
}
