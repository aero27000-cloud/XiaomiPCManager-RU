// BAML string record patcher for Xiaomi PC Manager's compiled XAML resources.
// WPF BAML stores plain text records as:
//   0x24 <varint size> <2 header bytes> <varint utf8 length> <utf8 bytes> <2 trailer bytes>
// where size counts everything after the record type byte (size field included).
// This replaces the whole string when it equals one of the sources and recomputes
// both the string length and the record size, so the replacement may have any length.
using System;
using System.Collections.Generic;
using System.Text;

public static class XpmBamlRu
{
    private static int VarLen(int v)
    {
        int n = 1;
        while (v >= 128) { v >>= 7; n++; }
        return n;
    }

    private static int ReadVar(byte[] d, int pos, out int len)
    {
        int v = 0, shift = 0, i = pos;
        while (i < d.Length)
        {
            byte b = d[i++];
            v |= (b & 0x7F) << shift;
            if ((b & 0x80) == 0) break;
            shift += 7;
        }
        len = i - pos;
        return v;
    }

    private static void WriteVar(List<byte> o, int v)
    {
        while (v >= 128) { o.Add((byte)((v & 0x7F) | 0x80)); v >>= 7; }
        o.Add((byte)v);
    }

    public static byte[] ReplaceAll(byte[] data, string[] froms, string[] tos, out int replaced)
    {
        replaced = 0;
        var output = new List<byte>(data.Length + 256);
        int p = 0;
        while (p < data.Length)
        {
            if (data[p] == 0x24 && p + 5 < data.Length)
            {
                int sizeLen;
                int size = ReadVar(data, p + 1, out sizeLen);
                int hdr = p + 1 + sizeLen;
                if (hdr + 3 <= data.Length)
                {
                    int lenLen;
                    int strLen = ReadVar(data, hdr + 2, out lenLen);
                    int sStart = hdr + 2 + lenLen;
                    if (strLen > 0 && size == sizeLen + 4 + lenLen + strLen && sStart + strLen + 2 <= data.Length)
                    {
                        string s = Encoding.UTF8.GetString(data, sStart, strLen);
                        bool done = false;
                        for (int k = 0; k < froms.Length; k++)
                        {
                            if (s != froms[k]) continue;
                            byte[] nb = Encoding.UTF8.GetBytes(tos[k]);
                            int nLenLen = VarLen(nb.Length);
                            int sizeLenNew = 1;
                            int nSize;
                            while (true)
                            {
                                nSize = sizeLenNew + 4 + nLenLen + nb.Length;
                                int calc = VarLen(nSize);
                                if (calc == sizeLenNew) break;
                                sizeLenNew = calc;
                            }
                            output.Add(0x24);
                            WriteVar(output, nSize);
                            output.Add(data[hdr]);
                            output.Add(data[hdr + 1]);
                            WriteVar(output, nb.Length);
                            output.AddRange(nb);
                            output.Add(data[sStart + strLen]);
                            output.Add(data[sStart + strLen + 1]);
                            p = sStart + strLen + 2;
                            replaced++;
                            done = true;
                            break;
                        }
                        if (done) continue;
                    }
                }
            }
            output.Add(data[p]);
            p++;
        }
        return output.ToArray();
    }
}
