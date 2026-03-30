import java.io.IOException;
import org.apache.hadoop.io.DoubleWritable;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Mapper;

public class StatsMapper extends Mapper<LongWritable, Text, Text, DoubleWritable> {
    private static final Text STATS_KEY = new Text("amount");
    private DoubleWritable amount = new DoubleWritable();

    @Override
    protected void map(LongWritable key, Text value, Context context)
        throws IOException, InterruptedException {
        String[] fields = value.toString().split(",");

        if (fields.length < 31) {
            return;
        }

        try {
            amount.set(Double.parseDouble(fields[29].trim()));
            context.write(STATS_KEY, amount);
        } catch (NumberFormatException e) {
            return;
        }
    }
}
