export type CustomerProject = {
  id: string;
  name: string;
  client: string;
  category: string;
  workStages?: ProjectWorkStage[];
  budget?: number;
  address?: string;
  progress?: number;
  siteLatitude?: number;
  siteLongitude?: number;
};

export const projectWorkStages = ['Architecture Designing', 'Grey Structure Construction', 'Fabrication & Finishing', 'Interior Designing'] as const;
export type ProjectWorkStage = typeof projectWorkStages[number];

export function stagesForCustomerProject(project: CustomerProject): ProjectWorkStage[] {
  if (project.workStages?.length) return projectWorkStages.filter(stage => project.workStages!.includes(stage));
  if (project.category === 'Grey Structure') return ['Grey Structure Construction'];
  if (project.category === 'Finishing') return ['Fabrication & Finishing', 'Interior Designing'];
  if (project.category === 'Overall Construction') return [...projectWorkStages];
  return [];
}

export function currentCustomerProjectStage(project: CustomerProject, progress = project.progress ?? 0): string {
  const stages = stagesForCustomerProject(project);
  if (!stages.length) return project.category;
  const index = Math.min(stages.length - 1, Math.floor(Math.max(0, Math.min(100, progress)) * stages.length / 100));
  return stages[index];
}

export function nextCustomerProjectStage(project: CustomerProject, progress = project.progress ?? 0): string {
  const stages = stagesForCustomerProject(project);
  if (!stages.length) return progress < 70 ? 'Grey structure' : 'Finishing works';
  const currentIndex = Math.min(stages.length - 1, Math.floor(Math.max(0, Math.min(100, progress)) * stages.length / 100));
  return stages[currentIndex + 1] ?? 'Final handover';
}

export type CustomerDeliveryRecord = {
  id: string;
  name: string;
  type: 'Material' | 'Labour' | 'Services';
  delivery: 'pending' | 'delivered' | 'none';
  quantity: number;
  unit: string;
  expected?: string;
  deliveredOn?: string;
  date: string;
  receipts?: Array<{ id: string; date: string; quantity: number; notes?: string }>;
};

export type CustomerProjectFinancials = { cost?: number };
