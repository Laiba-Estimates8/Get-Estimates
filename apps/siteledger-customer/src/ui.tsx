import { BlurView } from 'expo-blur';
import { LinearGradient } from 'expo-linear-gradient';
import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import { ComponentProps, ReactNode } from 'react';
import { Platform, Pressable, StyleSheet, Text, TextInput, TextInputProps, TextProps, TextStyle, useWindowDimensions, View } from 'react-native';

export const color = {
  deepEmerald: '#103D7A', deepEmeraldDark: '#071B3D', lilacMist: '#B9D8FC', voltYellow: '#B9D8FC',
  ink: '#17243A', muted: '#66768D', forest: '#124C93', leaf: '#1D65B8', accent: '#3D92EB',
  bg: '#F2F5FA', white: '#FFFFFF', surface: '#F8FAFD', line: '#D7E1EF', tint: '#E9F1FC', amber: '#B8D7F5', warm: '#F0F5FC',
  error: '#B83D56', navInactive: '#8290A5',
};

export type IconName = ComponentProps<typeof MaterialCommunityIcons>['name'];
const filledIcons: Partial<Record<IconName, IconName>> = {
  'home-variant-outline': 'home-variant',
  'clipboard-list-outline': 'clipboard-list',
  'layers-triple-outline': 'layers-triple',
  'cog-outline': 'cog',
  'bell-outline': 'bell',
  'view-dashboard-outline': 'view-dashboard',
  'folder-outline': 'folder',
  'book-open-outline': 'book-open-variant',
  'truck-outline': 'truck',
  'file-chart-outline': 'file-chart',
  'office-building-outline': 'office-building',
  'check-circle-outline': 'check-circle',
};

export function Icon({ name, size = 22, tint = color.deepEmerald, filled = true }: { name: IconName; size?: number; tint?: string; filled?: boolean }) {
  return <MaterialCommunityIcons aria-hidden={true} accessible={false} name={filled ? filledIcons[name] ?? name : name} size={size} color={tint} />;
}

export function Copy({ variant = 'body', style, ...props }: TextProps & { variant?: 'body' | 'small' | 'title' | 'section' | 'strong' | 'label' }) {
  return <Text {...props} style={[styles[variant], style]} />;
}

export function Card({ children }: { children: ReactNode }) {
  const { width } = useWindowDimensions();
  return <View style={glass.shadow}><View style={[styles.card, width < 350 && styles.cardNarrow, width < 390 && width >= 350 && styles.cardCompact]}>
    <BlurView pointerEvents="none" tint="light" intensity={14} experimentalBlurMethod={Platform.OS === 'android' ? 'dimezisBlurView' : undefined} style={StyleSheet.absoluteFill} />
    <LinearGradient pointerEvents="none" colors={['#FFFFFFEE', '#F0F6FFEE']} start={{ x: 0, y: 0 }} end={{ x: 1, y: 1 }} style={StyleSheet.absoluteFill} />
    {children}
  </View></View>;
}

export function Button({ label, icon, onPress, secondary, disabled }: { label: string; icon?: IconName; onPress: () => void; secondary?: boolean; disabled?: boolean }) {
  return <Pressable accessibilityRole="button" accessibilityLabel={label} disabled={disabled} onPress={onPress}
    style={({ pressed }) => [styles.button, secondary && styles.secondary, (pressed || disabled) && styles.dim]}>
    {!secondary && <LinearGradient pointerEvents="none" colors={['#53A5F5', '#1768CE']} start={{ x: 0, y: 0 }} end={{ x: 1, y: 1 }} style={StyleSheet.absoluteFill} />}
    {icon && <Icon name={icon} size={20} tint={secondary ? color.deepEmerald : color.white} />}
    <Copy variant="strong" style={{ color: secondary ? color.deepEmerald : color.white }}>{label}</Copy>
  </Pressable>;
}

export function Field({ label, labelStyle, ...props }: TextInputProps & { label: string; labelStyle?: TextStyle }) {
  return <View style={{ gap: 6 }}>
    <Copy variant="strong" style={labelStyle}>{label}</Copy>
    <TextInput accessibilityLabel={label} placeholderTextColor={color.muted} {...props} style={styles.field} />
  </View>;
}

export function Choices<T extends string>({ values, value, onChange, labelFor = option => option }: { values: readonly T[]; value: T; onChange: (value: T) => void; labelFor?: (option: T) => string }) {
  return <View style={styles.choices}>
    {values.map(option => <Pressable key={option} accessibilityRole="button" accessibilityState={{ selected: option === value }}
      onPress={() => onChange(option)} style={[styles.chip, option === value && styles.activeChip]}>
      <Copy variant="small" style={{ color: option === value ? color.white : color.muted }}>{labelFor(option)}</Copy>
    </Pressable>)}
  </View>;
}

export function Empty({ icon, title, detail }: { icon: IconName; title: string; detail: string }) {
  return <Card><View style={styles.empty}>
    <View style={styles.iconBox}><Icon name={icon} size={25} /></View>
    <Copy variant="section">{title}</Copy>
    <Copy variant="small" style={{ textAlign: 'center' }}>{detail}</Copy>
  </View></Card>;
}

export const styles = StyleSheet.create({
  body: { fontFamily: 'Manrope_500Medium', color: color.ink, fontSize: 15, lineHeight: 23 },
  small: { fontFamily: 'Manrope_500Medium', color: color.muted, fontSize: 14, lineHeight: 21 },
  title: { fontFamily: 'Manrope_800ExtraBold', color: color.ink, fontSize: 30, lineHeight: 38, letterSpacing: -0.9 },
  section: { fontFamily: 'Manrope_800ExtraBold', color: color.ink, fontSize: 19, lineHeight: 26, letterSpacing: -0.5 },
  strong: { fontFamily: 'Manrope_700Bold', color: color.ink, fontSize: 14, lineHeight: 20 },
  label: { fontFamily: 'Manrope_800ExtraBold', color: color.deepEmerald, fontSize: 11, lineHeight: 17, letterSpacing: 1.0, textTransform: 'uppercase' },
  card: { padding: 18, borderRadius: 24, overflow: 'hidden', backgroundColor: color.white, borderWidth: 1, borderColor: '#DFE7F2', borderTopColor: color.white, borderLeftColor: color.white, gap: 13 },
  cardCompact: { padding: 16 },
  cardNarrow: { padding: 14, borderRadius: 18, gap: 10 },
  button: { overflow: 'hidden', backgroundColor: color.accent, borderRadius: 18, minHeight: 54, paddingHorizontal: 18, paddingVertical: 13, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8, borderWidth: 1, borderColor: '#3984DA' },
  secondary: { backgroundColor: color.white, borderColor: '#BFD2EB' },
  dim: { opacity: 0.62 },
  field: { borderWidth: 1, borderColor: color.line, backgroundColor: color.surface, borderRadius: 16, minHeight: 54, paddingHorizontal: 15, paddingVertical: 11, fontFamily: 'Manrope_500Medium', fontSize: 15, color: color.ink },
  choices: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  chip: { borderRadius: 30, borderWidth: 1, borderColor: color.line, paddingHorizontal: 13, paddingVertical: 9, backgroundColor: color.surface },
  activeChip: { backgroundColor: color.forest, borderColor: color.forest },
  empty: { alignItems: 'center', gap: 8, paddingVertical: 18, paddingHorizontal: 5 },
  iconBox: { width: 45, height: 45, borderRadius: 14, alignItems: 'center', justifyContent: 'center', backgroundColor: color.tint },
  row: { flexDirection: 'row', alignItems: 'center', gap: 11 },
  grow: { flex: 1, minWidth: 0 },
  divider: { height: 1, backgroundColor: color.line },
});

const glass = StyleSheet.create({ shadow: { borderRadius: 24, shadowColor: '#102B50', shadowOpacity: 0.1, shadowRadius: 20, shadowOffset: { width: 0, height: 8 }, elevation: 4 } });

export function AppBackdrop() { return <View pointerEvents="none" style={StyleSheet.absoluteFill}>
  <LinearGradient colors={['#F7F9FC', '#EEF3F9', '#F8FAFD']} style={StyleSheet.absoluteFill} />
  <View style={{ position: 'absolute', top: -110, right: -130, width: 330, height: 330, borderRadius: 170, backgroundColor: '#4C9AF010' }} />
  <View style={{ position: 'absolute', bottom: 90, left: -180, width: 340, height: 340, borderRadius: 180, backgroundColor: '#4C9AF00C' }} />
</View>; }

export function AuthBackdrop() { return <View pointerEvents="none" style={StyleSheet.absoluteFill}>
  <LinearGradient colors={['#061A3A', '#0B326C', '#0A4D91']} style={StyleSheet.absoluteFill} />
  <View style={{ position: 'absolute', top: -115, right: -145, width: 350, height: 350, borderRadius: 180, backgroundColor: '#5EAEFF22' }} />
  <View style={{ position: 'absolute', bottom: 70, left: -175, width: 340, height: 340, borderRadius: 180, backgroundColor: '#83C5FF14' }} />
</View>; }
